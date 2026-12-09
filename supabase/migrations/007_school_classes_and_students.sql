-- ============================================================
-- Migration 007: Add School Classes & Students (Idempotent)
-- Paste and run this in your Supabase SQL Editor to add all
-- 5 classes and 42 students without wiping existing data.
-- ============================================================

-- 1. Ensure all 5 classes exist
INSERT INTO classes (name) VALUES
  ('Primary - II A'),
  ('Primary - II B'),
  ('Pre-Vocational'),
  ('Vocational - A'),
  ('Vocational - B')
ON CONFLICT (name) DO NOTHING;

-- 2. Insert students by looking up each class_id by name
DO $$
DECLARE
  v_primary_2a UUID;
  v_primary_2b UUID;
  v_pre_voc    UUID;
  v_voc_a      UUID;
  v_voc_b      UUID;
BEGIN
  SELECT id INTO v_primary_2a FROM classes WHERE name = 'Primary - II A';
  SELECT id INTO v_primary_2b FROM classes WHERE name = 'Primary - II B';
  SELECT id INTO v_pre_voc    FROM classes WHERE name = 'Pre-Vocational';
  SELECT id INTO v_voc_a      FROM classes WHERE name = 'Vocational - A';
  SELECT id INTO v_voc_b      FROM classes WHERE name = 'Vocational - B';

  -- Primary - II A (10)
  INSERT INTO students (name, roll_no, class_id) VALUES
    ('Arya',              '1',  v_primary_2a),
    ('Charithrya',        '2',  v_primary_2a),
    ('Gulla Raveendra',   '3',  v_primary_2a),
    ('Gowrav Gowda C R',  '4',  v_primary_2a),
    ('Mahanthesh',        '5',  v_primary_2a),
    ('Poorvi R',          '6',  v_primary_2a),
    ('Prasanna',          '7',  v_primary_2a),
    ('Vinod Nayka',       '8',  v_primary_2a),
    ('Pratheek',          '9',  v_primary_2a),
    ('Mahesh Kumar',      '10', v_primary_2a)
  ON CONFLICT (roll_no, class_id) DO UPDATE SET name = EXCLUDED.name;

  -- Primary - II B (9)
  INSERT INTO students (name, roll_no, class_id) VALUES
    ('Buthik Gowda',      '1',  v_primary_2b),
    ('Chethan B',         '2',  v_primary_2b),
    ('Deepika N',         '3',  v_primary_2b),
    ('Lakshmikanth',      '4',  v_primary_2b),
    ('Nagappa',           '5',  v_primary_2b),
    ('Sai Kiran',         '6',  v_primary_2b),
    ('Atharva',           '7',  v_primary_2b),
    ('Lalith Kumar',      '8',  v_primary_2b),
    ('Maruthi',           '9',  v_primary_2b)
  ON CONFLICT (roll_no, class_id) DO UPDATE SET name = EXCLUDED.name;

  -- Pre-Vocational (8)
  INSERT INTO students (name, roll_no, class_id) VALUES
    ('Dilip',             '1',  v_pre_voc),
    ('Mahamad Ibrahim',   '2',  v_pre_voc),
    ('Yashwanth T M',     '3',  v_pre_voc),
    ('Nithin S',          '4',  v_pre_voc),
    ('Sagar',             '5',  v_pre_voc),
    ('Mansith M',         '6',  v_pre_voc),
    ('Sagar C',           '7',  v_pre_voc),
    ('Chinmayi',          '8',  v_pre_voc)
  ON CONFLICT (roll_no, class_id) DO UPDATE SET name = EXCLUDED.name;

  -- Vocational - A (7)
  INSERT INTO students (name, roll_no, class_id) VALUES
    ('Mahesh Kumar',      '1',  v_voc_a),
    ('Yashwanth R',       '2',  v_voc_a),
    ('Thanush',           '3',  v_voc_a),
    ('Sumukh Nandan D M', '4',  v_voc_a),
    ('Sai Yugandar',      '5',  v_voc_a),
    ('Vinod C',           '6',  v_voc_a),
    ('Haridatha',         '7',  v_voc_a)
  ON CONFLICT (roll_no, class_id) DO UPDATE SET name = EXCLUDED.name;

  -- Vocational - B (8)
  INSERT INTO students (name, roll_no, class_id) VALUES
    ('Girinandan',        '1',  v_voc_b),
    ('Nagabushan M',      '2',  v_voc_b),
    ('Kiran Kumar N',     '3',  v_voc_b),
    ('Manojna M',         '4',  v_voc_b),
    ('Koushik B N',       '5',  v_voc_b),
    ('Mahamad Ayan',      '6',  v_voc_b),
    ('Sushil Gowda',      '7',  v_voc_b),
    ('Sanjana S',         '8',  v_voc_b)
  ON CONFLICT (roll_no, class_id) DO UPDATE SET name = EXCLUDED.name;
END $$;
