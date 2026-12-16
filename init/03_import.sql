BEGIN;
CREATE TABLE mongodb_raw (
    raw_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    document jsonb NOT NULL CHECK (jsonb_typeof(document)='object')
);
-- Таблиця імпорту має поля persons та власний ідентифікатор MongoDB.
CREATE TABLE mongodb_person (
    source_id text PRIMARY KEY,
    surname text NOT NULL, first_name text NOT NULL, gender text NOT NULL,
    mobile_phone text NOT NULL,
    activity_id integer NOT NULL REFERENCES activity(activity_id),
    country_id integer NOT NULL REFERENCES countries(country_id),
    city_id integer NOT NULL,
    email text NOT NULL UNIQUE,
    age_group_id smallint NOT NULL REFERENCES age_groups(age_group_id),
    FOREIGN KEY (country_id,city_id) REFERENCES cities(country_id,city_id)
);
CREATE TABLE persons_copy (LIKE persons INCLUDING ALL);
-- LIKE не копіює зовнішні ключі; додаємо явно, щоб DBeaver бачив зв'язки.
ALTER TABLE persons_copy
    ADD FOREIGN KEY (activity_id) REFERENCES activity(activity_id),
    ADD FOREIGN KEY (country_id) REFERENCES countries(country_id),
    ADD FOREIGN KEY (country_id,city_id) REFERENCES cities(country_id,city_id),
    ADD FOREIGN KEY (age_group_id) REFERENCES age_groups(age_group_id);
CREATE PROCEDURE import_mongodb_person()
LANGUAGE plpgsql SET search_path = pg_catalog, public, pg_temp AS $$
BEGIN
    TRUNCATE mongodb_person, persons_copy RESTART IDENTITY;
    INSERT INTO mongodb_person(source_id,surname,first_name,gender,mobile_phone,activity_id,country_id,city_id,email,age_group_id)
    SELECT coalesce(document #>> '{_id,$oid}',document->>'_id'),
        document->>'surname',document->>'first_name',document->>'gender',document->>'mobile_phone',
        coalesce(document #>> '{activity_id,$numberInt}', document->>'activity_id')::integer,
        coalesce(document #>> '{country_id,$numberInt}', document->>'country_id')::integer,
        coalesce(document #>> '{city_id,$numberInt}', document->>'city_id')::integer,
        document->>'email',
        coalesce(document #>> '{age_group_id,$numberInt}', document->>'age_group_id')::smallint
    FROM mongodb_raw;
    INSERT INTO persons_copy OVERRIDING SYSTEM VALUE SELECT * FROM persons;
    -- Синхронізуємо sequence після копіювання явних person_id.
    PERFORM setval(pg_get_serial_sequence('public.persons_copy','person_id'),
        coalesce((SELECT max(person_id) FROM persons_copy),1), EXISTS(SELECT 1 FROM persons_copy));
    INSERT INTO persons_copy(surname,first_name,gender,mobile_phone,activity_id,country_id,city_id,email,age_group_id)
    SELECT surname,first_name,gender,mobile_phone,activity_id,country_id,city_id,email,age_group_id
    FROM mongodb_person ON CONFLICT(email) DO NOTHING;
END;
$$;
REVOKE ALL ON PROCEDURE import_mongodb_person() FROM PUBLIC;
-- NDJSON: один JSON-об'єкт на рядок, без табуляцій. CSV-режим з нетиповою лапкою
-- зберігає звичайні JSON-лапки та зворотні слеші без змін.
COPY mongodb_raw(document) FROM '/import/mongodb_person.txt'
WITH (FORMAT csv, DELIMITER E'\t', QUOTE E'\x01');
CALL import_mongodb_person();
COMMIT;
