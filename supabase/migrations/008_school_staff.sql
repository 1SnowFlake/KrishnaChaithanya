-- ============================================================
-- Migration 008: Add School Staff (Idempotent & Email-Safe)
-- Paste and run this in your Supabase SQL Editor to add all
-- 16 staff members for Admin Staff Attendance tracking.
-- Default password for all accounts: Test@123
-- ============================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";
SET search_path = public, auth, extensions;

-- Drop legacy role check constraint if it exists on older database setups
ALTER TABLE profiles DROP CONSTRAINT IF EXISTS profiles_role_check;

DO $$
DECLARE
  v_staff       RECORD;
  v_existing_id UUID;
  v_user_id     UUID;
  v_pw          TEXT := crypt('Test@123', gen_salt('bf'));
BEGIN
  FOR v_staff IN
    SELECT * FROM (VALUES
      ('b0000000-0000-0000-0000-000000000001'::UUID, 'Veena',                 'veena@school.com',           'Head Mistress'),
      ('b0000000-0000-0000-0000-000000000002'::UUID, 'Geetha Nayak',          'geetha.nayak@school.com',    'Assistant Teacher'),
      ('b0000000-0000-0000-0000-000000000003'::UUID, 'Latha R',               'latha.r@school.com',         'Assistant Teacher'),
      ('b0000000-0000-0000-0000-000000000004'::UUID, 'Bhagyamma B',           'bhagyamma.b@school.com',     'Assistant Teacher'),
      ('b0000000-0000-0000-0000-000000000005'::UUID, 'Rajamma R',             'rajamma.r@school.com',       'Assistant Teacher'),
      ('b0000000-0000-0000-0000-000000000006'::UUID, 'Jayamma',               'jayamma@school.com',         'Warden'),
      ('b0000000-0000-0000-0000-000000000007'::UUID, 'Nalina',                'nalina@school.com',          'Cook'),
      ('b0000000-0000-0000-0000-000000000008'::UUID, 'Manjulamma',            'manjulamma@school.com',      'Cook'),
      ('b0000000-0000-0000-0000-000000000009'::UUID, 'Rangamma',              'rangamma@school.com',        'Aya'),
      ('b0000000-0000-0000-0000-000000000010'::UUID, 'Hanumakka',             'hanumakka@school.com',       'Aya'),
      ('b0000000-0000-0000-0000-000000000011'::UUID, 'Madamma',               'madamma@school.com',         'Aya'),
      ('b0000000-0000-0000-0000-000000000012'::UUID, 'Gali Anjaneyepu',       'gali.anjaneyepu@school.com', 'Watchman'),
      ('b0000000-0000-0000-0000-000000000013'::UUID, 'Kiran S Savekhar',      'kiran.savekhar@school.com',  'Psychologist'),
      ('b0000000-0000-0000-0000-000000000014'::UUID, 'Narayan Singh',         'narayan.singh@school.com',   'Dance Master'),
      ('b0000000-0000-0000-0000-000000000015'::UUID, 'Mejar Dr Guruprakash',  'guruprakash@school.com',     'Doctor'),
      ('b0000000-0000-0000-0000-000000000016'::UUID, 'Sarojamma',             'sarojamma@school.com',       'Physiotherapist')
    ) AS t(id, name, email, role)
  LOOP
    -- Check if a user with this email already exists
    SELECT id INTO v_existing_id
    FROM auth.users
    WHERE lower(email) = lower(v_staff.email)
    LIMIT 1;

    IF v_existing_id IS NOT NULL THEN
      v_user_id := v_existing_id;

      UPDATE auth.users
      SET encrypted_password = v_pw,
          email_confirmed_at = COALESCE(email_confirmed_at, now()),
          raw_user_meta_data = jsonb_build_object('name', v_staff.name, 'role', v_staff.role),
          updated_at = now()
      WHERE id = v_user_id;
    ELSE
      v_user_id := v_staff.id;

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
      VALUES (
        '00000000-0000-0000-0000-000000000000',
        v_user_id,
        'authenticated', 'authenticated',
        v_staff.email,
        v_pw,
        now(),
        '{"provider":"email","providers":["email"]}'::jsonb,
        jsonb_build_object('name', v_staff.name, 'role', v_staff.role),
        false, now(), now(),
        '', '', '', '', '', '', '', ''
      )
      ON CONFLICT (id) DO UPDATE
        SET email = EXCLUDED.email,
            encrypted_password = EXCLUDED.encrypted_password,
            email_confirmed_at = COALESCE(auth.users.email_confirmed_at, now()),
            raw_user_meta_data = EXCLUDED.raw_user_meta_data,
            updated_at = now();
    END IF;

    INSERT INTO auth.identities (
      id, user_id, provider_id, provider,
      identity_data, last_sign_in_at,
      created_at, updated_at
    )
    SELECT
      gen_random_uuid(),
      v_user_id,
      v_user_id::text,
      'email',
      jsonb_build_object(
        'sub', v_user_id::text,
        'email', v_staff.email,
        'email_verified', true
      ),
      now(), now(), now()
    WHERE NOT EXISTS (
      SELECT 1 FROM auth.identities
      WHERE user_id = v_user_id AND provider = 'email'
    );

    -- Ensure profile exists and has the right name/role
    INSERT INTO profiles (id, name, email, role, is_active)
    VALUES (v_user_id, v_staff.name, v_staff.email, v_staff.role, true)
    ON CONFLICT (id) DO UPDATE
      SET name = EXCLUDED.name,
          email = EXCLUDED.email,
          role = EXCLUDED.role,
          is_active = true;
  END LOOP;

  -- Assign each of the 5 classes to its teacher by email
  UPDATE classes SET primary_teacher_id = (SELECT id FROM profiles WHERE lower(email) = 'veena@school.com' LIMIT 1)        WHERE name = 'Primary - II A';
  UPDATE classes SET primary_teacher_id = (SELECT id FROM profiles WHERE lower(email) = 'geetha.nayak@school.com' LIMIT 1) WHERE name = 'Primary - II B';
  UPDATE classes SET primary_teacher_id = (SELECT id FROM profiles WHERE lower(email) = 'latha.r@school.com' LIMIT 1)      WHERE name = 'Pre-Vocational';
  UPDATE classes SET primary_teacher_id = (SELECT id FROM profiles WHERE lower(email) = 'bhagyamma.b@school.com' LIMIT 1)  WHERE name = 'Vocational - A';
  UPDATE classes SET primary_teacher_id = (SELECT id FROM profiles WHERE lower(email) = 'rajamma.r@school.com' LIMIT 1)    WHERE name = 'Vocational - B';
END $$;
