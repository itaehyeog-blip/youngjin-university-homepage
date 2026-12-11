-- 게시판 + 토큰 로그인 DB 설정 (Supabase SQL Editor에서 실행)
-- 선행 조건: setup_accounts.sql 실행 (accounts 테이블, login_account 함수)

CREATE TABLE IF NOT EXISTS public.posts (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  author text NOT NULL, title text NOT NULL, content text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS public.comments (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  post_id bigint NOT NULL REFERENCES public.posts(id) ON DELETE CASCADE,
  author text NOT NULL, content text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.posts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.comments ENABLE ROW LEVEL SECURITY;

-- 세션 테이블: 로그인 시 발급한 토큰 보관 (7일 유효)
CREATE TABLE IF NOT EXISTS public.sessions (
  token text PRIMARY KEY,
  username text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  expires_at timestamptz NOT NULL DEFAULT now() + interval '7 days'
);
ALTER TABLE public.sessions ENABLE ROW LEVEL SECURITY;

-- 로그인: 성공 시 토큰 반환, 실패 시 NULL
CREATE OR REPLACE FUNCTION public.sign_in(p_username text, p_password text) RETURNS text
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, extensions AS $$
DECLARE v_token text;
BEGIN
  IF NOT public.login_account(p_username, p_password) THEN RETURN NULL; END IF;
  v_token := encode(extensions.gen_random_bytes(32), 'hex');
  INSERT INTO public.sessions (token, username) VALUES (v_token, p_username);
  RETURN v_token;
END; $$;

-- 로그아웃: 토큰 삭제
CREATE OR REPLACE FUNCTION public.sign_out(p_token text) RETURNS boolean
LANGUAGE sql SECURITY DEFINER SET search_path = public AS $$
  WITH d AS (DELETE FROM public.sessions WHERE token = p_token RETURNING 1)
  SELECT EXISTS (SELECT 1 FROM d);
$$;

-- 토큰으로 사용자 확인 (만료 전 토큰만 유효)
CREATE OR REPLACE FUNCTION public.current_user_by_token(p_token text) RETURNS text
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT s.username FROM public.sessions s WHERE s.token = p_token AND s.expires_at > now();
$$;

CREATE OR REPLACE FUNCTION public.create_post(p_token text, p_title text, p_content text) RETURNS bigint
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE v_user text; v_id bigint;
BEGIN
  v_user := public.current_user_by_token(p_token);
  IF v_user IS NULL THEN RAISE EXCEPTION 'auth_failed'; END IF;
  IF length(trim(p_title)) = 0 OR length(trim(p_content)) = 0 THEN RAISE EXCEPTION 'empty_input'; END IF;
  INSERT INTO public.posts (author, title, content) VALUES (v_user, left(p_title, 200), p_content) RETURNING id INTO v_id;
  RETURN v_id;
END; $$;

CREATE OR REPLACE FUNCTION public.create_comment(p_token text, p_post_id bigint, p_content text) RETURNS bigint
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE v_user text; v_id bigint;
BEGIN
  v_user := public.current_user_by_token(p_token);
  IF v_user IS NULL THEN RAISE EXCEPTION 'auth_failed'; END IF;
  IF length(trim(p_content)) = 0 THEN RAISE EXCEPTION 'empty_input'; END IF;
  INSERT INTO public.comments (post_id, author, content) VALUES (p_post_id, v_user, p_content) RETURNING id INTO v_id;
  RETURN v_id;
END; $$;

CREATE OR REPLACE FUNCTION public.list_posts() RETURNS TABLE(id bigint, author text, title text, created_at timestamptz)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT p.id, p.author, p.title, p.created_at FROM public.posts p ORDER BY p.id DESC;
$$;

CREATE OR REPLACE FUNCTION public.get_post(p_id bigint) RETURNS TABLE(id bigint, author text, title text, content text, created_at timestamptz)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT p.id, p.author, p.title, p.content, p.created_at FROM public.posts p WHERE p.id = p_id;
$$;

CREATE OR REPLACE FUNCTION public.list_comments(p_post_id bigint) RETURNS TABLE(id bigint, author text, content text, created_at timestamptz)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT c.id, c.author, c.content, c.created_at FROM public.comments c WHERE c.post_id = p_post_id ORDER BY c.id;
$$;

-- 권한: 공개 키(anon)는 함수 실행만 가능, 테이블 직접 접근은 불가
REVOKE ALL ON FUNCTION public.sign_in(text,text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.sign_out(text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.current_user_by_token(text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.create_post(text,text,text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.create_comment(text,bigint,text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.sign_in(text,text) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.sign_out(text) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.current_user_by_token(text) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.create_post(text,text,text) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.create_comment(text,bigint,text) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.list_posts() TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_post(bigint) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.list_comments(bigint) TO anon, authenticated;
