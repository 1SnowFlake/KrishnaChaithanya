-- ============================================================
-- School Attendance App – Seed Data
-- Run AFTER 003_rls.sql
--
-- Creates: 1 admin, 2 teachers, 2 classes, 10 students,
--          1 holiday, and the default settings row.
--
-- All seed users have password:  Test@123
-- ============================================================

-- ── Fixed UUIDs so foreign keys are predictable ─────────────
-- Admin:     a0000000-0000-0000-0000-000000000001
-- Teacher 1: a0000000-0000-0000-0000-000000000002
-- Teacher 2: a0000000-0000-0000-0000-000000000003
-- Class 1-A: c0000000-0000-0000-0000-000000000001
-- Class 2-B: c0000000-0000-0000-0000-000000000002

-- ============================================================
-- 1. Create auth users
--    The trigger on auth.users (handle_new_user) will auto-
--    create a row in profiles for each user.
-- ============================================================
INSERT INTO auth.users (
  instance_id, id, aud, role, email,
  encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data,
  is_super_admin, created_at, updated_at,
  confirmation_token, recovery_token,
  email_change, email_change_token_new,
  email_change_token_current, phone_change,
  phone_change_token, reauthentication_token
)
VALUES
  -- Admin
  (
    '00000000-0000-0000-0000-000000000000',
    'a0000000-0000-0000-0000-000000000001',
    'authenticated', 'authenticated',
    'admin@school.com',
    crypt('Test@123', gen_salt('bf')),
    now(),
    '{"provider":"email","providers":["email"]}',
    '{"name":"Admin User","role":"admin"}',
    false, now(), now(),
    '', '', '', '', '', '', '', ''
  ),
  -- Teacher 1
  (
    '00000000-0000-0000-0000-000000000000',
    'a0000000-0000-0000-0000-000000000002',
    'authenticated', 'authenticated',
    'teacher1@school.com',
    crypt('Test@123', gen_salt('bf')),
    now(),
    '{"provider":"email","providers":["email"]}',
    '{"name":"Rahul Sharma","role":"teacher"}',
    false, now(), now(),
    '', '', '', '', '', '', '', ''
  ),
  -- Teacher 2
  (
    '00000000-0000-0000-0000-000000000003',
    'authenticated', 'authenticated',
    'teacher2@school.com',
    crypt('Test@123', gen_salt('bf')),
    now(),
    '{"provider":"email","providers":["email"]}',
    '{"name":"Priya Patel","role":"teacher"}',
    false, now(), now(),
    '', '', '', '', '', '', '', ''
  );

-- Identity rows (required for email/password login to work)
INSERT INTO auth.identities (
  id, user_id, provider_id, provider,
  identity_data, last_sign_in_at,
  created_at, updated_at
)
VALUES
  (
    gen_random_uuid(),
    'a0000000-0000-0000-0000-000000000001',
    'a0000000-0000-0000-0000-000000000001',
    'email',
    jsonb_build_object(
      'sub', 'a0000000-0000-0000-0000-000000000001',
      'email', 'admin@school.com',
      'email_verified', true
    ),
    now(), now(), now()
  ),
  (
    gen_random_uuid(),
    'a0000000-0000-0000-0000-000000000002',
    'a0000000-0000-0000-0000-000000000002',
    'email',
    jsonb_build_object(
      'sub', 'a0000000-0000-0000-0000-000000000002',
      'email', 'teacher1@school.com',
      'email_verified', true
    ),
    now(), now(), now()
  ),
  (
    gen_random_uuid(),
    'a0000000-0000-0000-0000-000000000003',
    'a0000000-0000-0000-0000-000000000003',
    'email',
    jsonb_build_object(
      'sub', 'a0000000-0000-0000-0000-000000000003',
      'email', 'teacher2@school.com',
      'email_verified', true
    ),
    now(), now(), now()
  );

-- ============================================================
-- 2. Classes  (the profiles already exist thanks to the trigger)
-- ============================================================
INSERT INTO classes (id, name, primary_teacher_id) VALUES
  ('c0000000-0000-0000-0000-000000000001', 'Primary - II A',
   'a0000000-0000-0000-0000-000000000002'),
  ('c0000000-0000-0000-0000-000000000002', 'Primary - II B',
   'a0000000-0000-0000-0000-000000000003'),
  ('c0000000-0000-0000-0000-000000000003', 'Pre-Vocational',
   'a0000000-0000-0000-0000-000000000002'),
  ('c0000000-0000-0000-0000-000000000004', 'Vocational - A',
   'a0000000-0000-0000-0000-000000000003'),
  ('c0000000-0000-0000-0000-000000000005', 'Vocational - B',
   'a0000000-0000-0000-0000-000000000002');

-- ============================================================
-- 3. Students  (42 total across 5 classes)
-- ============================================================
INSERT INTO students (name, roll_no, class_id) VALUES
  -- Primary - II A (10)
  ('Arya',                 '1',  'c0000000-0000-0000-0000-000000000001'),
  ('Charithrya',           '2',  'c0000000-0000-0000-0000-000000000001'),
  ('Gulla Raveendra',      '3',  'c0000000-0000-0000-0000-000000000001'),
  ('Gowrav Gowda C R',     '4',  'c0000000-0000-0000-0000-000000000001'),
  ('Mahanthesh',           '5',  'c0000000-0000-0000-0000-000000000001'),
  ('Poorvi R',             '6',  'c0000000-0000-0000-0000-000000000001'),
  ('Prasanna',             '7',  'c0000000-0000-0000-0000-000000000001'),
  ('Vinod Nayka',          '8',  'c0000000-0000-0000-0000-000000000001'),
  ('Pratheek',             '9',  'c0000000-0000-0000-0000-000000000001'),
  ('Mahesh Kumar',         '10', 'c0000000-0000-0000-0000-000000000001'),
  -- Primary - II B (9)
  ('Buthik Gowda',         '1',  'c0000000-0000-0000-0000-000000000002'),
  ('Chethan B',            '2',  'c0000000-0000-0000-0000-000000000002'),
  ('Deepika N',            '3',  'c0000000-0000-0000-0000-000000000002'),
  ('Lakshmikanth',         '4',  'c0000000-0000-0000-0000-000000000002'),
  ('Nagappa',              '5',  'c0000000-0000-0000-0000-000000000002'),
  ('Sai Kiran',            '6',  'c0000000-0000-0000-0000-000000000002'),
  ('Atharva',              '7',  'c0000000-0000-0000-0000-000000000002'),
  ('Lalith Kumar',         '8',  'c0000000-0000-0000-0000-000000000002'),
  ('Maruthi',              '9',  'c0000000-0000-0000-0000-000000000002'),
  -- Pre-Vocational (8)
  ('Dilip',                '1',  'c0000000-0000-0000-0000-000000000003'),
  ('Mahamad Ibrahim',      '2',  'c0000000-0000-0000-0000-000000000003'),
  ('Yashwanth T M',        '3',  'c0000000-0000-0000-0000-000000000003'),
  ('Nithin S',             '4',  'c0000000-0000-0000-0000-000000000003'),
  ('Sagar',                '5',  'c0000000-0000-0000-0000-000000000003'),
  ('Mansith M',            '6',  'c0000000-0000-0000-0000-000000000003'),
  ('Sagar C',              '7',  'c0000000-0000-0000-0000-000000000003'),
  ('Chinmayi',             '8',  'c0000000-0000-0000-0000-000000000003'),
  -- Vocational - A (7)
  ('Mahesh Kumar',         '1',  'c0000000-0000-0000-0000-000000000004'),
  ('Yashwanth R',          '2',  'c0000000-0000-0000-0000-000000000004'),
  ('Thanush',              '3',  'c0000000-0000-0000-0000-000000000004'),
  ('Sumukh Nandan D M',    '4',  'c0000000-0000-0000-0000-000000000004'),
  ('Sai Yugandar',         '5',  'c0000000-0000-0000-0000-000000000004'),
  ('Vinod C',              '6',  'c0000000-0000-0000-0000-000000000004'),
  ('Haridatha',            '7',  'c0000000-0000-0000-0000-000000000004'),
  -- Vocational - B (8)
  ('Girinandan',           '1',  'c0000000-0000-0000-0000-000000000005'),
  ('Nagabushan M',         '2',  'c0000000-0000-0000-0000-000000000005'),
  ('Kiran Kumar N',        '3',  'c0000000-0000-0000-0000-000000000005'),
  ('Manojna M',            '4',  'c0000000-0000-0000-0000-000000000005'),
  ('Koushik B N',          '5',  'c0000000-0000-0000-0000-000000000005'),
  ('Mahamad Ayan',         '6',  'c0000000-0000-0000-0000-000000000005'),
  ('Sushil Gowda',         '7',  'c0000000-0000-0000-0000-000000000005'),
  ('Sanjana S',            '8',  'c0000000-0000-0000-0000-000000000005');

-- ============================================================
-- 4. One holiday (Republic Day 2027)
-- ============================================================
INSERT INTO holidays (name, start_date, end_date) VALUES
  ('Republic Day', '2027-01-26', '2027-01-26');

-- ============================================================
-- 5. Default settings row
-- ============================================================
INSERT INTO settings (
  morning_cutoff, afternoon_cutoff,
  weekly_off_days, low_attendance_threshold, timezone
) VALUES (
  '10:30:00', '14:30:00',
  '{0}',       -- Sunday off
  75.00,
  'Asia/Kolkata'
);

