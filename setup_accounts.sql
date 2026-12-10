-- 영진전문대 홈페이지 계정 테이블 및 로그인 함수 (Supabase SQL Editor에서 실행)

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA extensions;

CREATE TABLE IF NOT EXISTS public.accounts (
  id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  username      text NOT NULL UNIQUE,
  password_hash text NOT NULL,
  created_at    timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.accounts ENABLE ROW LEVEL SECURITY;

CREATE OR REPLACE FUNCTION public.login_account(p_username text, p_password text) RETURNS boolean LANGUAGE sql SECURITY DEFINER SET search_path = public, extensions AS $$ SELECT EXISTS (SELECT 1 FROM public.accounts WHERE username = p_username AND password_hash = extensions.crypt(p_password, password_hash)); $$;

CREATE OR REPLACE FUNCTION public.signup_account(p_username text, p_password text) RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$ BEGIN IF length(p_password) < 6 THEN RAISE EXCEPTION 'password_too_short'; END IF; INSERT INTO public.accounts (username, password_hash) VALUES (p_username, extensions.crypt(p_password, extensions.gen_salt('bf'))); RETURN true; EXCEPTION WHEN unique_violation THEN RAISE EXCEPTION 'username_taken'; END; $$;

REVOKE ALL ON FUNCTION public.login_account(text,text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.signup_account(text,text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.login_account(text,text) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.signup_account(text,text) TO anon, authenticated;

-- 테스트 계정
INSERT INTO public.accounts (username, password_hash) VALUES
  ('test01', extensions.crypt('test1234!', extensions.gen_salt('bf'))),
  ('test02', extensions.crypt('test5678!', extensions.gen_salt('bf')))
ON CONFLICT (username) DO NOTHING;
