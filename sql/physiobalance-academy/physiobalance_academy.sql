-- =====================================================
-- PHYSIO BALANCE ACADÉMIE — SQL Setup (idempotent — safe to re-run)
-- Prefix: physiobalanceschool_
-- Run this in Supabase SQL Editor
-- =====================================================

-- ── 1. TABLES ─────────────────────────────────────────
-- (CREATE TABLE IF NOT EXISTS = pas d'erreur si déjà existant)

CREATE TABLE IF NOT EXISTS physiobalance_school_courses (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name        TEXT NOT NULL,
  description TEXT,
  code        TEXT UNIQUE NOT NULL,
  color       TEXT DEFAULT '#1A6FB5',
  icon        TEXT DEFAULT 'book-open',
  is_active   BOOLEAN DEFAULT true,
  created_at  TIMESTAMPTZ DEFAULT NOW(),
  updated_at  TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS physiobalance_school_students (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  code_acces  TEXT UNIQUE NOT NULL,
  name        TEXT NOT NULL,
  email       TEXT,
  avatar_url  TEXT,
  notes       TEXT,
  is_active   BOOLEAN DEFAULT true,
  created_at  TIMESTAMPTZ DEFAULT NOW(),
  updated_at  TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS physiobalance_school_professors (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  code_acces  TEXT UNIQUE NOT NULL,
  name        TEXT NOT NULL,
  email       TEXT,
  avatar_url  TEXT,
  bio         TEXT,
  course_id   UUID REFERENCES physiobalance_school_courses(id) ON DELETE SET NULL,
  is_active   BOOLEAN DEFAULT true,
  created_at  TIMESTAMPTZ DEFAULT NOW(),
  updated_at  TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS physiobalance_school_enrollments (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id  UUID NOT NULL REFERENCES physiobalance_school_students(id) ON DELETE CASCADE,
  course_id   UUID NOT NULL REFERENCES physiobalance_school_courses(id) ON DELETE CASCADE,
  enrolled_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(student_id, course_id)
);

CREATE TABLE IF NOT EXISTS physiobalance_school_documents (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  course_id   UUID NOT NULL REFERENCES physiobalance_school_courses(id) ON DELETE CASCADE,
  title       TEXT NOT NULL,
  description TEXT,
  file_url    TEXT,
  file_type   TEXT DEFAULT 'pdf',
  size_bytes  BIGINT,
  uploaded_by UUID REFERENCES physiobalance_school_professors(id) ON DELETE SET NULL,
  is_visible  BOOLEAN DEFAULT true,
  created_at  TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS physiobalance_school_assignments (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  course_id    UUID NOT NULL REFERENCES physiobalance_school_courses(id) ON DELETE CASCADE,
  title        TEXT NOT NULL,
  instructions TEXT,
  due_date     TIMESTAMPTZ,
  max_score    INTEGER DEFAULT 100,
  is_active    BOOLEAN DEFAULT true,
  created_at   TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS physiobalance_school_submissions (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  assignment_id UUID NOT NULL REFERENCES physiobalance_school_assignments(id) ON DELETE CASCADE,
  student_id    UUID NOT NULL REFERENCES physiobalance_school_students(id) ON DELETE CASCADE,
  file_url      TEXT,
  text_content  TEXT,
  submitted_at  TIMESTAMPTZ DEFAULT NOW(),
  grade         NUMERIC,
  feedback      TEXT,
  graded_at     TIMESTAMPTZ,
  UNIQUE(assignment_id, student_id)
);

CREATE TABLE IF NOT EXISTS physiobalance_school_exams (
  id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  course_id        UUID NOT NULL REFERENCES physiobalance_school_courses(id) ON DELETE CASCADE,
  title            TEXT NOT NULL,
  instructions     TEXT,
  questions        JSONB NOT NULL DEFAULT '[]',
  duration_minutes INTEGER DEFAULT 60,
  start_at         TIMESTAMPTZ,
  end_at           TIMESTAMPTZ,
  is_active        BOOLEAN DEFAULT false,
  created_at       TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS physiobalance_school_exam_results (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  exam_id      UUID NOT NULL REFERENCES physiobalance_school_exams(id) ON DELETE CASCADE,
  student_id   UUID NOT NULL REFERENCES physiobalance_school_students(id) ON DELETE CASCADE,
  answers      JSONB DEFAULT '{}',
  score        NUMERIC,
  started_at   TIMESTAMPTZ DEFAULT NOW(),
  submitted_at TIMESTAMPTZ,
  is_submitted BOOLEAN DEFAULT false,
  UNIQUE(exam_id, student_id)
);

CREATE TABLE IF NOT EXISTS physiobalance_school_grades (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id  UUID NOT NULL REFERENCES physiobalance_school_students(id) ON DELETE CASCADE,
  course_id   UUID NOT NULL REFERENCES physiobalance_school_courses(id) ON DELETE CASCADE,
  type        TEXT NOT NULL DEFAULT 'manual',
  title       TEXT,
  grade       NUMERIC NOT NULL,
  max_grade   NUMERIC DEFAULT 100,
  notes       TEXT,
  graded_by   UUID REFERENCES physiobalance_school_professors(id) ON DELETE SET NULL,
  created_at  TIMESTAMPTZ DEFAULT NOW()
);

-- ── 2. RLS ACTIVATION ─────────────────────────────────
-- (ENABLE RLS est idempotent — pas d'erreur si déjà activé)

ALTER TABLE physiobalance_school_courses       ENABLE ROW LEVEL SECURITY;
ALTER TABLE physiobalance_school_students      ENABLE ROW LEVEL SECURITY;
ALTER TABLE physiobalance_school_professors    ENABLE ROW LEVEL SECURITY;
ALTER TABLE physiobalance_school_enrollments   ENABLE ROW LEVEL SECURITY;
ALTER TABLE physiobalance_school_documents     ENABLE ROW LEVEL SECURITY;
ALTER TABLE physiobalance_school_assignments   ENABLE ROW LEVEL SECURITY;
ALTER TABLE physiobalance_school_submissions   ENABLE ROW LEVEL SECURITY;
ALTER TABLE physiobalance_school_exams         ENABLE ROW LEVEL SECURITY;
ALTER TABLE physiobalance_school_exam_results  ENABLE ROW LEVEL SECURITY;
ALTER TABLE physiobalance_school_grades        ENABLE ROW LEVEL SECURITY;

-- ── 3. POLICIES ───────────────────────────────────────
-- DROP IF EXISTS avant chaque CREATE pour éviter "policy already exists"

-- courses
DROP POLICY IF EXISTS "anon read courses"  ON physiobalance_school_courses;
DROP POLICY IF EXISTS "auth all courses"   ON physiobalance_school_courses;
CREATE POLICY "anon read courses" ON physiobalance_school_courses FOR SELECT TO anon USING (true);
CREATE POLICY "auth all courses"  ON physiobalance_school_courses FOR ALL TO authenticated USING (true) WITH CHECK (true);

-- students
DROP POLICY IF EXISTS "anon read students" ON physiobalance_school_students;
DROP POLICY IF EXISTS "auth all students"  ON physiobalance_school_students;
CREATE POLICY "anon read students" ON physiobalance_school_students FOR SELECT TO anon USING (true);
CREATE POLICY "auth all students"  ON physiobalance_school_students FOR ALL TO authenticated USING (true) WITH CHECK (true);

-- professors
DROP POLICY IF EXISTS "anon read professors" ON physiobalance_school_professors;
DROP POLICY IF EXISTS "auth all professors"  ON physiobalance_school_professors;
CREATE POLICY "anon read professors" ON physiobalance_school_professors FOR SELECT TO anon USING (true);
CREATE POLICY "auth all professors"  ON physiobalance_school_professors FOR ALL TO authenticated USING (true) WITH CHECK (true);

-- enrollments
DROP POLICY IF EXISTS "anon read enrollments" ON physiobalance_school_enrollments;
DROP POLICY IF EXISTS "auth all enrollments"  ON physiobalance_school_enrollments;
CREATE POLICY "anon read enrollments" ON physiobalance_school_enrollments FOR SELECT TO anon USING (true);
CREATE POLICY "auth all enrollments"  ON physiobalance_school_enrollments FOR ALL TO authenticated USING (true) WITH CHECK (true);

-- documents
DROP POLICY IF EXISTS "anon read documents"   ON physiobalance_school_documents;
DROP POLICY IF EXISTS "anon insert documents" ON physiobalance_school_documents;
DROP POLICY IF EXISTS "anon update documents" ON physiobalance_school_documents;
DROP POLICY IF EXISTS "anon delete documents" ON physiobalance_school_documents;
DROP POLICY IF EXISTS "auth all documents"    ON physiobalance_school_documents;
CREATE POLICY "anon read documents"   ON physiobalance_school_documents FOR SELECT TO anon USING (is_visible = true);
CREATE POLICY "anon insert documents" ON physiobalance_school_documents FOR INSERT TO anon WITH CHECK (true);
CREATE POLICY "anon update documents" ON physiobalance_school_documents FOR UPDATE TO anon USING (true);
CREATE POLICY "anon delete documents" ON physiobalance_school_documents FOR DELETE TO anon USING (true);
CREATE POLICY "auth all documents"    ON physiobalance_school_documents FOR ALL TO authenticated USING (true) WITH CHECK (true);

-- assignments
DROP POLICY IF EXISTS "anon read assignments"   ON physiobalance_school_assignments;
DROP POLICY IF EXISTS "anon insert assignments" ON physiobalance_school_assignments;
DROP POLICY IF EXISTS "anon update assignments" ON physiobalance_school_assignments;
DROP POLICY IF EXISTS "auth all assignments"    ON physiobalance_school_assignments;
CREATE POLICY "anon read assignments"   ON physiobalance_school_assignments FOR SELECT TO anon USING (is_active = true);
CREATE POLICY "anon insert assignments" ON physiobalance_school_assignments FOR INSERT TO anon WITH CHECK (true);
CREATE POLICY "anon update assignments" ON physiobalance_school_assignments FOR UPDATE TO anon USING (true);
CREATE POLICY "auth all assignments"    ON physiobalance_school_assignments FOR ALL TO authenticated USING (true) WITH CHECK (true);

-- submissions
DROP POLICY IF EXISTS "anon read submissions"   ON physiobalance_school_submissions;
DROP POLICY IF EXISTS "anon insert submissions" ON physiobalance_school_submissions;
DROP POLICY IF EXISTS "anon update submissions" ON physiobalance_school_submissions;
DROP POLICY IF EXISTS "auth all submissions"    ON physiobalance_school_submissions;
CREATE POLICY "anon read submissions"   ON physiobalance_school_submissions FOR SELECT TO anon USING (true);
CREATE POLICY "anon insert submissions" ON physiobalance_school_submissions FOR INSERT TO anon WITH CHECK (true);
CREATE POLICY "anon update submissions" ON physiobalance_school_submissions FOR UPDATE TO anon USING (true);
CREATE POLICY "auth all submissions"    ON physiobalance_school_submissions FOR ALL TO authenticated USING (true) WITH CHECK (true);

-- exams
DROP POLICY IF EXISTS "anon read exams"   ON physiobalance_school_exams;
DROP POLICY IF EXISTS "anon insert exams" ON physiobalance_school_exams;
DROP POLICY IF EXISTS "anon update exams" ON physiobalance_school_exams;
DROP POLICY IF EXISTS "auth all exams"    ON physiobalance_school_exams;
CREATE POLICY "anon read exams"   ON physiobalance_school_exams FOR SELECT TO anon USING (true);
CREATE POLICY "anon insert exams" ON physiobalance_school_exams FOR INSERT TO anon WITH CHECK (true);
CREATE POLICY "anon update exams" ON physiobalance_school_exams FOR UPDATE TO anon USING (true);
CREATE POLICY "auth all exams"    ON physiobalance_school_exams FOR ALL TO authenticated USING (true) WITH CHECK (true);

-- exam_results
DROP POLICY IF EXISTS "anon read exam_results"   ON physiobalance_school_exam_results;
DROP POLICY IF EXISTS "anon insert exam_results" ON physiobalance_school_exam_results;
DROP POLICY IF EXISTS "anon update exam_results" ON physiobalance_school_exam_results;
DROP POLICY IF EXISTS "auth all exam_results"    ON physiobalance_school_exam_results;
CREATE POLICY "anon read exam_results"   ON physiobalance_school_exam_results FOR SELECT TO anon USING (true);
CREATE POLICY "anon insert exam_results" ON physiobalance_school_exam_results FOR INSERT TO anon WITH CHECK (true);
CREATE POLICY "anon update exam_results" ON physiobalance_school_exam_results FOR UPDATE TO anon USING (true);
CREATE POLICY "auth all exam_results"    ON physiobalance_school_exam_results FOR ALL TO authenticated USING (true) WITH CHECK (true);

-- grades
DROP POLICY IF EXISTS "anon read grades"   ON physiobalance_school_grades;
DROP POLICY IF EXISTS "anon insert grades" ON physiobalance_school_grades;
DROP POLICY IF EXISTS "anon update grades" ON physiobalance_school_grades;
DROP POLICY IF EXISTS "auth all grades"    ON physiobalance_school_grades;
CREATE POLICY "anon read grades"   ON physiobalance_school_grades FOR SELECT TO anon USING (true);
CREATE POLICY "anon insert grades" ON physiobalance_school_grades FOR INSERT TO anon WITH CHECK (true);
CREATE POLICY "anon update grades" ON physiobalance_school_grades FOR UPDATE TO anon USING (true);
CREATE POLICY "auth all grades"    ON physiobalance_school_grades FOR ALL TO authenticated USING (true) WITH CHECK (true);

-- ── 4. STORAGE BUCKETS ────────────────────────────────
-- (ON CONFLICT DO NOTHING = pas d'erreur si déjà existant)

INSERT INTO storage.buckets (id, name, public)
  VALUES ('physiobalance-academy-docs', 'physiobalance-academy-docs', true)
  ON CONFLICT (id) DO NOTHING;

INSERT INTO storage.buckets (id, name, public)
  VALUES ('physiobalance-academy-submissions', 'physiobalance-academy-submissions', true)
  ON CONFLICT (id) DO NOTHING;

-- Storage policies
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE policyname = 'school-documents public read' AND tablename = 'objects') THEN
    CREATE POLICY "school-documents public read"
      ON storage.objects FOR SELECT TO public
      USING (bucket_id IN ('school-documents', 'school-submissions'));
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE policyname = 'school-documents anon upload' AND tablename = 'objects') THEN
    CREATE POLICY "school-documents anon upload"
      ON storage.objects FOR INSERT TO anon
      WITH CHECK (bucket_id IN ('school-documents', 'school-submissions'));
  END IF;
END $$;
