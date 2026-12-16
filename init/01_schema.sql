BEGIN;
CREATE TABLE activity (
    activity_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL UNIQUE
);
CREATE TABLE countries (
    country_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL UNIQUE
);
CREATE TABLE cities (
    city_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    country_id integer NOT NULL REFERENCES countries(country_id),
    name text NOT NULL,
    UNIQUE (country_id, name),
    UNIQUE (country_id, city_id)
);
CREATE TABLE age_groups (
    age_group_id smallint PRIMARY KEY CHECK (age_group_id BETWEEN 1 AND 7),
    label text NOT NULL UNIQUE
);
CREATE TABLE persons (
    person_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    surname text NOT NULL CHECK (btrim(surname) <> ''),
    first_name text NOT NULL CHECK (btrim(first_name) <> ''),
    gender text NOT NULL CHECK (btrim(gender) <> ''),
    mobile_phone text NOT NULL CHECK (mobile_phone ~ '^\([0-9]{3}\) [0-9]{3}-[0-9]{4}$'),
    activity_id integer NOT NULL REFERENCES activity(activity_id),
    country_id integer NOT NULL REFERENCES countries(country_id),
    city_id integer NOT NULL,
    email text NOT NULL UNIQUE CHECK (email ~ '^[^@,;[:space:]]+@[^@,;.[:space:]]+(\.[^@,;.[:space:]]+)+$'),
    age_group_id smallint NOT NULL REFERENCES age_groups(age_group_id),
    CONSTRAINT persons_city_fk FOREIGN KEY (country_id, city_id)
        REFERENCES cities(country_id, city_id)
);
CREATE TABLE passwords (
    person_id bigint PRIMARY KEY REFERENCES persons(person_id) ON DELETE CASCADE,
    password text NOT NULL UNIQUE
);
CREATE TABLE platforms (
    platform_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL UNIQUE
);
CREATE TABLE my_profiles (
    profile_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    person_id bigint NOT NULL REFERENCES persons(person_id) ON DELETE CASCADE,
    platform_id integer NOT NULL REFERENCES platforms(platform_id),
    username text NOT NULL,
    profile_url text NOT NULL,
    UNIQUE (platform_id, username)
);
CREATE TABLE blogs (
    blog_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    profile_id bigint NOT NULL REFERENCES my_profiles(profile_id) ON DELETE CASCADE,
    topic text NOT NULL,
    multimedia_type text NOT NULL,
    content_features text NOT NULL
);
CREATE TABLE videos (
    video_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    profile_id bigint NOT NULL REFERENCES my_profiles(profile_id) ON DELETE CASCADE,
    video_code text NOT NULL,
    video_date date NOT NULL,
    format text NOT NULL,
    duration interval NOT NULL CHECK (duration > interval '0 seconds'),
    UNIQUE (profile_id, video_code)
);
CREATE TABLE music (
    music_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    profile_id bigint NOT NULL REFERENCES my_profiles(profile_id) ON DELETE CASCADE,
    composition_code text NOT NULL,
    composition_date date NOT NULL,
    composition_name text NOT NULL,
    format text NOT NULL,
    UNIQUE (profile_id, composition_code)
);
CREATE TABLE photos (
    photo_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    profile_id bigint NOT NULL REFERENCES my_profiles(profile_id) ON DELETE CASCADE,
    photo_code text NOT NULL,
    photo_date date NOT NULL,
    photo_name text NOT NULL,
    UNIQUE (profile_id, photo_code)
);
CREATE INDEX persons_activity_idx ON persons(activity_id);
CREATE INDEX persons_city_idx ON persons(country_id, city_id);
CREATE INDEX persons_age_idx ON persons(age_group_id);
CREATE INDEX profiles_person_idx ON my_profiles(person_id);
CREATE INDEX blogs_profile_idx ON blogs(profile_id);
-- Решта таблиць мають індекс UNIQUE, що починається з profile_id.

-- Алгоритм зі сторінок 6–7. Access Asc використовує ANSI-код;
-- для кирилиці відтворюємо Windows-1251, а не Unicode-код PostgreSQL ascii().
CREATE FUNCTION lab_password(p_id bigint, p_age smallint, p_first text, p_surname text)
RETURNS text LANGUAGE plpgsql IMMUTABLE STRICT AS $$
DECLARE first_code integer;
BEGIN
    BEGIN
        first_code := get_byte(convert_to(left(p_surname, 1), 'WIN1251'), 0);
    EXCEPTION WHEN untranslatable_character THEN
        -- Для символів поза Windows-1251 використовуємо Unicode.
        first_code := ascii(left(p_surname, 1));
    END;
    RETURN chr(p_age + 70) || p_id::text || right(p_first, 1) || first_code::text;
END;
$$;
CREATE FUNCTION create_person_password() RETURNS trigger
LANGUAGE plpgsql SET search_path = pg_catalog, public, pg_temp AS $$
BEGIN
    INSERT INTO passwords(person_id, password)
    VALUES (NEW.person_id, lab_password(NEW.person_id, NEW.age_group_id, NEW.first_name, NEW.surname));
    RETURN NEW;
END;
$$;
CREATE TRIGGER persons_password_after_insert AFTER INSERT ON persons
FOR EACH ROW EXECUTE FUNCTION create_person_password();

CREATE VIEW v_persons AS
SELECT p.person_id, p.surname, p.first_name, p.gender, p.mobile_phone,
       a.name AS activity, co.name AS country, ci.name AS city, p.email,
       ag.label AS age_group
FROM persons p JOIN activity a USING (activity_id)
JOIN countries co ON co.country_id=p.country_id
JOIN cities ci ON ci.city_id=p.city_id AND ci.country_id=p.country_id
JOIN age_groups ag USING (age_group_id);
CREATE VIEW v_passwords AS
SELECT p.person_id, p.surname, pw.password FROM persons p JOIN passwords pw USING (person_id);
CREATE VIEW v_profiles AS
SELECT pr.profile_id, p.person_id, p.surname, p.first_name,
       pl.name AS platform, pr.username, pr.profile_url
FROM my_profiles pr JOIN persons p USING (person_id) JOIN platforms pl USING (platform_id);
CREATE VIEW v_network_activity AS
SELECT pr.person_id, pr.profile_id, pl.name AS platform, 'blog' AS kind, b.topic AS title, NULL::date AS published_on
FROM blogs b JOIN my_profiles pr USING (profile_id) JOIN platforms pl USING (platform_id)
UNION ALL
SELECT pr.person_id, pr.profile_id, pl.name, 'video', v.video_code, v.video_date
FROM videos v JOIN my_profiles pr USING (profile_id) JOIN platforms pl USING (platform_id)
UNION ALL
SELECT pr.person_id, pr.profile_id, pl.name, 'music', m.composition_name, m.composition_date
FROM music m JOIN my_profiles pr USING (profile_id) JOIN platforms pl USING (platform_id)
UNION ALL
SELECT pr.person_id, pr.profile_id, pl.name, 'photo', ph.photo_name, ph.photo_date
FROM photos ph JOIN my_profiles pr USING (profile_id) JOIN platforms pl USING (platform_id);
CREATE VIEW v_activity_report AS
SELECT p.person_id, p.surname, p.first_name,
       count(n.kind) FILTER (WHERE n.kind='blog') AS blogs,
       count(n.kind) FILTER (WHERE n.kind='video') AS videos,
       count(n.kind) FILTER (WHERE n.kind='music') AS music,
       count(n.kind) FILTER (WHERE n.kind='photo') AS photos,
       count(n.kind) AS total
FROM persons p LEFT JOIN v_network_activity n USING (person_id)
GROUP BY p.person_id, p.surname, p.first_name;
CREATE VIEW v_country_report AS
SELECT co.country_id, co.name AS country, count(p.person_id) AS users_count
FROM countries co LEFT JOIN persons p USING (country_id)
GROUP BY co.country_id, co.name;

-- Еквівалент реєстраційної форми. Повертає лише новий код і пароль.
CREATE FUNCTION register_person(p_surname text, p_first_name text, p_gender text,
    p_phone text, p_activity_id integer, p_country_id integer, p_city_id integer,
    p_email text, p_age_group_id integer)
RETURNS TABLE (person_id bigint, password text)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, public, pg_temp AS $$
DECLARE new_id bigint;
BEGIN
    INSERT INTO persons AS p (surname, first_name, gender, mobile_phone, activity_id,
        country_id, city_id, email, age_group_id)
    VALUES (p_surname, p_first_name, p_gender, p_phone, p_activity_id,
        p_country_id, p_city_id, p_email, p_age_group_id)
    RETURNING p.person_id INTO new_id;
    RETURN QUERY SELECT pw.person_id, pw.password FROM passwords pw WHERE pw.person_id = new_id;
END;
$$;
-- Еквівалент форми активності. Неправильний пароль -> 0 рядків.
-- LEFT JOIN дозволяє показати нового користувача навіть без активності.
CREATE FUNCTION user_activity(p_login text, p_password text)
RETURNS TABLE (person_id bigint, surname text, first_name text, kind text,
    platform text, title text, published_on date)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, public, pg_temp AS $$
    SELECT p.person_id, p.surname, p.first_name, n.kind, n.platform, n.title, n.published_on
    FROM persons p JOIN passwords pw USING (person_id)
    LEFT JOIN v_network_activity n USING (person_id)
    WHERE p_login='user' AND pw.password=p_password;
$$;
-- Режим користувача: окреме підключення DBeaver без читання чужих таблиць.
CREATE ROLE web2_user LOGIN PASSWORD 'web2_demo';
REVOKE ALL ON SCHEMA public FROM PUBLIC;
GRANT USAGE ON SCHEMA public TO web2_user;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA public FROM PUBLIC;
GRANT SELECT ON activity, countries, cities, age_groups TO web2_user;
GRANT EXECUTE ON FUNCTION register_person(text,text,text,text,integer,integer,integer,text,integer),
    user_activity(text,text) TO web2_user;
COMMIT;
