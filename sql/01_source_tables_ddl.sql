-- =====================================================================
-- 01_source_tables_ddl.sql
-- Source (raw/staging) tables for Member Assessment pipeline
-- Domain: Healthcare Insurance
-- Types are kept generic (VARCHAR/DATE/TIMESTAMP/INT) so they run on
-- PostgreSQL, Redshift, MySQL, and (with minor edits) Athena/Hive.
-- =====================================================================

DROP TABLE IF EXISTS src_assessment;
DROP TABLE IF EXISTS src_member_phone;
DROP TABLE IF EXISTS src_member_address;
DROP TABLE IF EXISTS src_member_id_xref;
DROP TABLE IF EXISTS src_member;
DROP TABLE IF EXISTS ref_assessment_status;
DROP TABLE IF EXISTS ref_plan;

-- ---------------------------------------------------------------------
-- Reference: insurance plans
-- ---------------------------------------------------------------------
CREATE TABLE ref_plan (
    plan_id         VARCHAR(10)  NOT NULL PRIMARY KEY,
    plan_name       VARCHAR(100) NOT NULL,
    plan_type       VARCHAR(20),               -- HMO / PPO / MEDICARE / MEDICAID
    active_flag     CHAR(1)      DEFAULT 'Y'
);

-- ---------------------------------------------------------------------
-- Reference: assessment status codes (raw codes arrive in src_assessment)
-- ---------------------------------------------------------------------
CREATE TABLE ref_assessment_status (
    status_code     VARCHAR(10)  NOT NULL PRIMARY KEY,
    status_desc     VARCHAR(50)  NOT NULL
);

-- ---------------------------------------------------------------------
-- Source 1: Member master (demographics)
-- ---------------------------------------------------------------------
CREATE TABLE src_member (
    member_id       VARCHAR(20)  NOT NULL PRIMARY KEY,
    first_name      VARCHAR(50),
    middle_name     VARCHAR(50),
    last_name       VARCHAR(50),
    dob             DATE,
    gender          CHAR(1),
    plan_id         VARCHAR(10),
    coverage_start  DATE,
    coverage_end    DATE,
    member_status   VARCHAR(10),               -- ACTIVE / TERMED
    source_system   VARCHAR(30),
    created_ts      TIMESTAMP,
    updated_ts      TIMESTAMP
);

-- ---------------------------------------------------------------------
-- Source 2: Member ID cross reference (external / internal ids)
-- One member can have several rows over time (is_current flag).
-- ---------------------------------------------------------------------
CREATE TABLE src_member_id_xref (
    xref_id         INT          NOT NULL PRIMARY KEY,
    member_id       VARCHAR(20)  NOT NULL,
    external_mem_id VARCHAR(30),               -- id from payer / enrollment vendor
    internal_mem_id VARCHAR(30),               -- id from internal core system
    is_current      CHAR(1)      DEFAULT 'Y',
    effective_date  DATE,
    end_date        DATE
);

-- ---------------------------------------------------------------------
-- Source 3: Member addresses (many per member)
-- ---------------------------------------------------------------------
CREATE TABLE src_member_address (
    address_id      INT          NOT NULL PRIMARY KEY,
    member_id       VARCHAR(20)  NOT NULL,
    address_type    VARCHAR(10),               -- HOME / MAIL / WORK
    address_line1   VARCHAR(100),
    address_line2   VARCHAR(100),
    city            VARCHAR(50),
    state           VARCHAR(30),
    zip_code        VARCHAR(10),
    is_primary      CHAR(1),
    updated_ts      TIMESTAMP
);

-- ---------------------------------------------------------------------
-- Source 4: Member phone numbers (many per member, mixed formats)
-- ---------------------------------------------------------------------
CREATE TABLE src_member_phone (
    phone_id        INT          NOT NULL PRIMARY KEY,
    member_id       VARCHAR(20)  NOT NULL,
    phone_type      VARCHAR(10),               -- MOBILE / HOME / WORK
    phone_number    VARCHAR(30),
    is_primary      CHAR(1),
    updated_ts      TIMESTAMP
);

-- ---------------------------------------------------------------------
-- Source 5: Assessments (HRA, SDOH, etc.) - many per member
-- ---------------------------------------------------------------------
CREATE TABLE src_assessment (
    assessment_id     INT          NOT NULL PRIMARY KEY,
    member_id         VARCHAR(20)  NOT NULL,
    assessment_type   VARCHAR(30),             -- HRA / SDOH / CARE_PLAN
    status_code       VARCHAR(10),             -- raw code, joins ref_assessment_status
    assigned_date     DATE,
    due_date          DATE,
    completed_date    DATE,
    updated_ts        TIMESTAMP
);
