-- =====================================================================
-- 03_target_table_and_reference_transform.sql
-- Target table + reference SQL showing the expected transformation
-- logic. Use the SELECT as the "expected output" to compare against
-- your Glue job result.
-- =====================================================================

DROP TABLE IF EXISTS tgt_member_assessment;
DROP TABLE IF EXISTS tgt_member_assessment_reject;

-- ---------------------------------------------------------------------
-- Final target: one row per member
-- ---------------------------------------------------------------------
CREATE TABLE tgt_member_assessment (
    member_id          VARCHAR(20)  NOT NULL PRIMARY KEY,
    external_mem_id    VARCHAR(30),
    internal_mem_id    VARCHAR(30),
    member_name        VARCHAR(150),
    dob                DATE,
    address            VARCHAR(300),
    phone_number       VARCHAR(20),     -- standardized 10 digits (US)
    assessment_status  VARCHAR(30),     -- NOT_STARTED / IN_PROGRESS / COMPLETED / EXPIRED / REFUSED / UNKNOWN
    etl_load_ts        TIMESTAMP
);

-- ---------------------------------------------------------------------
-- Reject table for rows failing data-quality rules
-- ---------------------------------------------------------------------
CREATE TABLE tgt_member_assessment_reject (
    member_id          VARCHAR(20),
    reject_reason      VARCHAR(200),
    etl_load_ts        TIMESTAMP
);

-- ---------------------------------------------------------------------
-- Transformation rules (what the Glue job should do)
--  1. Name       : TRIM, INITCAP, "First Middle-Initial Last"
--  2. Member ids : use xref row where is_current = 'Y'
--  3. Address    : primary address, "line1, line2, city, state zip"
--                  (fallback: any address, latest updated_ts)
--  4. Phone      : primary phone, strip non-digits, keep last 10 digits
--  5. Assessment : latest assessment per member (max updated_ts),
--                  status code mapped via ref_assessment_status;
--                  no assessment -> NOT_STARTED; unmapped code -> UNKNOWN
--  6. DQ         : dob NULL -> goes to reject table
-- ---------------------------------------------------------------------

-- Reference transformation (works on Postgres/Redshift/MySQL as written).
-- NOTE: name casing is NOT applied below (M1008 stays '  priya  SHARMA'
-- trimmed only). In the Glue job apply initcap() to first/last name
-- (Spark: F.initcap(F.trim(col))); expected M1008 = 'Priya Sharma'.
-- Phone cleanup can also be REGEXP_REPLACE(phone_number,'[^0-9]','','g').
INSERT INTO tgt_member_assessment
SELECT
    m.member_id,
    x.external_mem_id,
    x.internal_mem_id,
    TRIM(m.first_name) ||
        CASE WHEN m.middle_name IS NOT NULL THEN ' ' || TRIM(m.middle_name) ELSE '' END ||
        ' ' || TRIM(m.last_name)                                         AS member_name,
    m.dob,
    CASE WHEN a.address_line1 IS NULL THEN NULL
         ELSE a.address_line1
              || CASE WHEN a.address_line2 IS NOT NULL THEN ', ' || a.address_line2 ELSE '' END
              || ', ' || a.city || ', ' || a.state || ' ' || a.zip_code
    END                                                                  AS address,
    p.phone_clean                                                        AS phone_number,
    COALESCE(CASE WHEN la.assessment_id IS NULL THEN 'NOT_STARTED' END,
             rs.status_desc, 'UNKNOWN')                                  AS assessment_status,
    CURRENT_TIMESTAMP                                                    AS etl_load_ts
FROM src_member m
LEFT JOIN src_member_id_xref x
       ON x.member_id = m.member_id AND x.is_current = 'Y'
LEFT JOIN (
    SELECT * FROM (
        SELECT ad.*,
               ROW_NUMBER() OVER (PARTITION BY member_id
                                  ORDER BY CASE WHEN is_primary='Y' THEN 0 ELSE 1 END,
                                           updated_ts DESC) AS rn
        FROM src_member_address ad) t
    WHERE rn = 1) a ON a.member_id = m.member_id
LEFT JOIN (
    SELECT member_id,
           RIGHT(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(phone_number,'-',''),' ',''),'(',''),')',''),'.',''), 10) AS phone_clean
    FROM (
        SELECT ph.*,
               ROW_NUMBER() OVER (PARTITION BY member_id
                                  ORDER BY CASE WHEN is_primary='Y' THEN 0 ELSE 1 END,
                                           updated_ts DESC) AS rn
        FROM src_member_phone ph) t
    WHERE rn = 1) p ON p.member_id = m.member_id
LEFT JOIN (
    SELECT * FROM (
        SELECT s.*,
               ROW_NUMBER() OVER (PARTITION BY member_id ORDER BY updated_ts DESC) AS rn
        FROM src_assessment s) t
    WHERE rn = 1) la ON la.member_id = m.member_id
LEFT JOIN ref_assessment_status rs ON rs.status_code = la.status_code
WHERE m.dob IS NOT NULL;

INSERT INTO tgt_member_assessment_reject
SELECT member_id, 'DOB is NULL', CURRENT_TIMESTAMP
FROM src_member
WHERE dob IS NULL;
