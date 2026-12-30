-- =====================================================================
-- 02_source_sample_data.sql
-- Sample data for the source tables. 12 members, deliberately
-- containing edge cases so the Glue transformations can be tested:
--
--  M1001 : clean record, everything present
--  M1002 : 2 addresses (HOME primary + MAIL)  -> pick primary
--  M1003 : 2 phones, phone in mixed format    -> normalize, pick primary
--  M1004 : 3 assessments (history)            -> pick latest
--  M1005 : NO assessment                      -> default 'NOT_STARTED'
--  M1006 : NO phone                           -> NULL phone
--  M1007 : NO address                         -> NULL address
--  M1008 : lowercase / padded name            -> standardize
--  M1009 : old xref (is_current='N') + new    -> pick current xref
--  M1010 : TERMED member                      -> optional filter
--  M1011 : NULL dob                           -> DQ reject / flag
--  M1012 : unknown assessment status code     -> DQ flag ('UNKNOWN')
-- =====================================================================

-- Reference data ------------------------------------------------------
INSERT INTO ref_plan VALUES ('PLN001', 'Gold HMO',          'HMO',      'Y');
INSERT INTO ref_plan VALUES ('PLN002', 'Silver PPO',        'PPO',      'Y');
INSERT INTO ref_plan VALUES ('PLN003', 'Medicare Advantage','MEDICARE', 'Y');
INSERT INTO ref_plan VALUES ('PLN004', 'State Medicaid',    'MEDICAID', 'Y');

INSERT INTO ref_assessment_status VALUES ('NS', 'NOT_STARTED');
INSERT INTO ref_assessment_status VALUES ('IP', 'IN_PROGRESS');
INSERT INTO ref_assessment_status VALUES ('CP', 'COMPLETED');
INSERT INTO ref_assessment_status VALUES ('EX', 'EXPIRED');
INSERT INTO ref_assessment_status VALUES ('RF', 'REFUSED');

-- src_member ----------------------------------------------------------
INSERT INTO src_member VALUES ('M1001','John',   'A','Smith',    '1980-03-15','M','PLN001','2024-01-01',NULL,        'ACTIVE','ENROLLMENT_SYS','2024-01-01 08:00:00','2025-06-01 09:00:00');
INSERT INTO src_member VALUES ('M1002','Maria',  NULL,'Garcia',  '1975-07-22','F','PLN002','2023-06-01',NULL,        'ACTIVE','ENROLLMENT_SYS','2023-06-01 08:00:00','2025-05-10 09:00:00');
INSERT INTO src_member VALUES ('M1003','Robert', 'J','Johnson',  '1962-11-02','M','PLN003','2022-01-01',NULL,        'ACTIVE','ENROLLMENT_SYS','2022-01-01 08:00:00','2025-04-18 09:00:00');
INSERT INTO src_member VALUES ('M1004','Emily',  NULL,'Davis',   '1990-01-30','F','PLN001','2024-03-01',NULL,        'ACTIVE','ENROLLMENT_SYS','2024-03-01 08:00:00','2025-07-01 09:00:00');
INSERT INTO src_member VALUES ('M1005','Michael','T','Brown',    '1985-09-09','M','PLN002','2024-05-01',NULL,        'ACTIVE','ENROLLMENT_SYS','2024-05-01 08:00:00','2025-02-11 09:00:00');
INSERT INTO src_member VALUES ('M1006','Sarah',  NULL,'Wilson',  '1958-04-12','F','PLN003','2021-01-01',NULL,        'ACTIVE','ENROLLMENT_SYS','2021-01-01 08:00:00','2025-03-03 09:00:00');
INSERT INTO src_member VALUES ('M1007','David',  'L','Martinez', '1971-12-25','M','PLN004','2023-09-01',NULL,        'ACTIVE','ENROLLMENT_SYS','2023-09-01 08:00:00','2025-01-20 09:00:00');
INSERT INTO src_member VALUES ('M1008','  priya ',NULL,' SHARMA','1993-06-18','F','PLN001','2024-02-01',NULL,        'ACTIVE','ENROLLMENT_SYS','2024-02-01 08:00:00','2025-08-05 09:00:00');
INSERT INTO src_member VALUES ('M1009','James',  'P','Anderson', '1949-08-08','M','PLN003','2020-01-01',NULL,        'ACTIVE','ENROLLMENT_SYS','2020-01-01 08:00:00','2025-09-09 09:00:00');
INSERT INTO src_member VALUES ('M1010','Linda',  NULL,'Thomas',  '1967-02-14','F','PLN002','2022-03-01','2025-03-31','TERMED','ENROLLMENT_SYS','2022-03-01 08:00:00','2025-04-01 09:00:00');
INSERT INTO src_member VALUES ('M1011','Kevin',  NULL,'Lee',     NULL,        'M','PLN001','2024-07-01',NULL,        'ACTIVE','ENROLLMENT_SYS','2024-07-01 08:00:00','2025-07-15 09:00:00');
INSERT INTO src_member VALUES ('M1012','Anita',  'R','Patel',    '1982-10-05','F','PLN004','2023-11-01',NULL,        'ACTIVE','ENROLLMENT_SYS','2023-11-01 08:00:00','2025-10-01 09:00:00');

-- src_member_id_xref --------------------------------------------------
INSERT INTO src_member_id_xref VALUES (1,  'M1001','EXT-90001','INT-50001','Y','2024-01-01',NULL);
INSERT INTO src_member_id_xref VALUES (2,  'M1002','EXT-90002','INT-50002','Y','2023-06-01',NULL);
INSERT INTO src_member_id_xref VALUES (3,  'M1003','EXT-90003','INT-50003','Y','2022-01-01',NULL);
INSERT INTO src_member_id_xref VALUES (4,  'M1004','EXT-90004','INT-50004','Y','2024-03-01',NULL);
INSERT INTO src_member_id_xref VALUES (5,  'M1005','EXT-90005','INT-50005','Y','2024-05-01',NULL);
INSERT INTO src_member_id_xref VALUES (6,  'M1006','EXT-90006','INT-50006','Y','2021-01-01',NULL);
INSERT INTO src_member_id_xref VALUES (7,  'M1007','EXT-90007','INT-50007','Y','2023-09-01',NULL);
INSERT INTO src_member_id_xref VALUES (8,  'M1008','EXT-90008','INT-50008','Y','2024-02-01',NULL);
INSERT INTO src_member_id_xref VALUES (9,  'M1009','EXT-80009','INT-40009','N','2020-01-01','2024-12-31'); -- old ids
INSERT INTO src_member_id_xref VALUES (10, 'M1009','EXT-90009','INT-50009','Y','2025-01-01',NULL);         -- current ids
INSERT INTO src_member_id_xref VALUES (11, 'M1010','EXT-90010','INT-50010','Y','2022-03-01',NULL);
INSERT INTO src_member_id_xref VALUES (12, 'M1011','EXT-90011','INT-50011','Y','2024-07-01',NULL);
INSERT INTO src_member_id_xref VALUES (13, 'M1012','EXT-90012','INT-50012','Y','2023-11-01',NULL);

-- src_member_address --------------------------------------------------
INSERT INTO src_member_address VALUES (1, 'M1001','HOME','123 Maple Street',  'Apt 4B','Austin',      'TX','73301','Y','2025-06-01 09:00:00');
INSERT INTO src_member_address VALUES (2, 'M1002','HOME','456 Oak Avenue',    NULL,    'Houston',     'TX','77001','Y','2025-05-10 09:00:00');
INSERT INTO src_member_address VALUES (3, 'M1002','MAIL','PO Box 998',        NULL,    'Houston',     'TX','77002','N','2025-05-10 09:00:00');
INSERT INTO src_member_address VALUES (4, 'M1003','HOME','789 Pine Road',     NULL,    'Phoenix',     'AZ','85001','Y','2025-04-18 09:00:00');
INSERT INTO src_member_address VALUES (5, 'M1004','HOME','12 Lakeview Drive', 'Unit 9','Seattle',     'WA','98101','Y','2025-07-01 09:00:00');
INSERT INTO src_member_address VALUES (6, 'M1005','HOME','88 Sunset Blvd',    NULL,    'Los Angeles', 'CA','90001','Y','2025-02-11 09:00:00');
INSERT INTO src_member_address VALUES (7, 'M1006','HOME','5 Elm Court',       NULL,    'Denver',      'CO','80201','Y','2025-03-03 09:00:00');
-- M1007 intentionally has NO address
INSERT INTO src_member_address VALUES (8, 'M1008','HOME','22 Rose Lane',      NULL,    'Chicago',     'IL','60601','Y','2025-08-05 09:00:00');
INSERT INTO src_member_address VALUES (9, 'M1009','HOME','900 Harbor Way',    NULL,    'Miami',       'FL','33101','Y','2025-09-09 09:00:00');
INSERT INTO src_member_address VALUES (10,'M1010','HOME','31 Cedar Street',   NULL,    'Boston',      'MA','02101','Y','2025-04-01 09:00:00');
INSERT INTO src_member_address VALUES (11,'M1011','HOME','7 Birch Place',     NULL,    'Atlanta',     'GA','30301','Y','2025-07-15 09:00:00');
INSERT INTO src_member_address VALUES (12,'M1012','HOME','65 River Road',     'Apt 2', 'Newark',      'NJ','07101','Y','2025-10-01 09:00:00');

-- src_member_phone (mixed formats on purpose) -------------------------
INSERT INTO src_member_phone VALUES (1, 'M1001','MOBILE','512-555-0101',   'Y','2025-06-01 09:00:00');
INSERT INTO src_member_phone VALUES (2, 'M1002','MOBILE','(713) 555-0102', 'Y','2025-05-10 09:00:00');
INSERT INTO src_member_phone VALUES (3, 'M1003','HOME',  '6025550103',     'N','2025-04-18 09:00:00');
INSERT INTO src_member_phone VALUES (4, 'M1003','MOBILE','+1 602 555 0133','Y','2025-04-18 09:00:00');
INSERT INTO src_member_phone VALUES (5, 'M1004','MOBILE','206.555.0104',   'Y','2025-07-01 09:00:00');
INSERT INTO src_member_phone VALUES (6, 'M1005','MOBILE','3105550105',     'Y','2025-02-11 09:00:00');
-- M1006 intentionally has NO phone
INSERT INTO src_member_phone VALUES (7, 'M1007','HOME',  '303-555-0107',   'Y','2025-01-20 09:00:00');
INSERT INTO src_member_phone VALUES (8, 'M1008','MOBILE','312 555 0108',   'Y','2025-08-05 09:00:00');
INSERT INTO src_member_phone VALUES (9, 'M1009','MOBILE','305-555-0109',   'Y','2025-09-09 09:00:00');
INSERT INTO src_member_phone VALUES (10,'M1010','HOME',  '617-555-0110',   'Y','2025-04-01 09:00:00');
INSERT INTO src_member_phone VALUES (11,'M1011','MOBILE','404-555-0111',   'Y','2025-07-15 09:00:00');
INSERT INTO src_member_phone VALUES (12,'M1012','MOBILE','973-555-0112',   'Y','2025-10-01 09:00:00');

-- src_assessment ------------------------------------------------------
INSERT INTO src_assessment VALUES (1,  'M1001','HRA','CP','2025-01-05','2025-02-05','2025-01-20','2025-01-20 10:00:00');
INSERT INTO src_assessment VALUES (2,  'M1002','HRA','IP','2025-05-01','2025-06-01',NULL,        '2025-05-10 10:00:00');
INSERT INTO src_assessment VALUES (3,  'M1003','HRA','NS','2025-04-01','2025-05-01',NULL,        '2025-04-18 10:00:00');
INSERT INTO src_assessment VALUES (4,  'M1004','HRA','EX','2024-04-01','2024-05-01',NULL,        '2024-05-02 10:00:00'); -- oldest
INSERT INTO src_assessment VALUES (5,  'M1004','HRA','IP','2025-03-01','2025-04-01',NULL,        '2025-03-15 10:00:00'); -- middle
INSERT INTO src_assessment VALUES (6,  'M1004','HRA','CP','2025-07-01','2025-08-01','2025-07-20','2025-07-20 10:00:00'); -- latest -> COMPLETED
-- M1005 intentionally has NO assessment
INSERT INTO src_assessment VALUES (7,  'M1006','SDOH','RF','2025-03-01','2025-04-01',NULL,       '2025-03-10 10:00:00');
INSERT INTO src_assessment VALUES (8,  'M1007','HRA','NS','2025-01-15','2025-02-15',NULL,        '2025-01-20 10:00:00');
INSERT INTO src_assessment VALUES (9,  'M1008','HRA','CP','2025-08-01','2025-09-01','2025-08-12','2025-08-12 10:00:00');
INSERT INTO src_assessment VALUES (10, 'M1009','HRA','IP','2025-09-01','2025-10-01',NULL,        '2025-09-15 10:00:00');
INSERT INTO src_assessment VALUES (11, 'M1010','HRA','EX','2025-03-01','2025-04-01',NULL,        '2025-04-02 10:00:00');
INSERT INTO src_assessment VALUES (12, 'M1011','HRA','NS','2025-07-10','2025-08-10',NULL,        '2025-07-15 10:00:00');
INSERT INTO src_assessment VALUES (13, 'M1012','HRA','ZZ','2025-10-01','2025-11-01',NULL,        '2025-10-05 10:00:00'); -- unknown code
