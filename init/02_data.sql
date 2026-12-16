BEGIN;
INSERT INTO activity(name) VALUES ('Освіта'), ('ІТ'), ('Маркетинг'), ('Мистецтво'), ('Медицина');
INSERT INTO countries(name) VALUES ('Україна'), ('Польща'), ('Німеччина');
INSERT INTO cities(country_id,name) VALUES
(1,'Дніпро'),(1,'Київ'),(1,'Львів'),(1,'Полтава'),(2,'Варшава'),(2,'Краків'),(3,'Берлін');
INSERT INTO age_groups VALUES (1,'12–15 років'),(2,'15–17 років'),(3,'17–20 років'),
(4,'20–30 років'),(5,'30–40 років'),(6,'40–60 років'),(7,'Старше 60 років');
INSERT INTO platforms(name) VALUES ('YouTube'),('Instagram'),('Facebook'),('WordPress'),('SoundCloud'),('Flickr');
-- Усі особи та профілі вигадані для лабораторної.
INSERT INTO persons(surname,first_name,gender,mobile_phone,activity_id,country_id,city_id,email,age_group_id) VALUES
('Коваленко','Олена','Ж','(067) 123-4567',3,1,1,'olena@example.com',5),
('Шевченко','Андрій','Ч','(050) 234-5678',2,1,2,'andrii@example.com',4),
('Мельник','Ірина','Ж','(063) 345-6789',1,1,3,'iryna@example.com',5),
('Бондар','Марко','Ч','(093) 456-7890',4,2,5,'marko@example.com',3),
('Ткаченко','Софія','Ж','(066) 567-8901',5,3,7,'sofia@example.com',6),
('Лисенко','Анна','Ж','(099) 678-9012',1,1,4,'anna@example.com',2);
INSERT INTO my_profiles(person_id,platform_id,username,profile_url) VALUES
(1,1,'olena_video','https://example.com/olena-video'),
(1,2,'olena_photo','https://example.com/olena-photo'),
(1,4,'olena_blog','https://example.com/olena-blog'),
(2,1,'andrii_video','https://example.com/andrii-video'),
(2,5,'andrii_music','https://example.com/andrii-music'),
(3,4,'iryna_blog','https://example.com/iryna-blog'),
(4,6,'marko_photo','https://example.com/marko-photo'),
(5,3,'sofia_social','https://example.com/sofia-social');
INSERT INTO blogs(profile_id,topic,multimedia_type,content_features) VALUES
(3,'Цифровий маркетинг','Фото та відео','Авторські матеріали'),
(3,'Подорожі Україною','Фото','Огляди'),
(6,'Освітні технології','Змішаний','Навчальний контент');
INSERT INTO videos(profile_id,video_code,video_date,format,duration) VALUES
(1,'VID001','2026-10-10','MP4','00:02:30'),
(1,'VID002','2026-11-12','MP4','00:08:15'),
(4,'VID003','2026-11-15','WebM','00:04:10');
INSERT INTO music(profile_id,composition_code,composition_date,composition_name,format) VALUES
(5,'M001','2026-09-20','Morning','MP3'),(5,'M002','2026-11-01','City Lights','FLAC');
INSERT INTO photos(profile_id,photo_code,photo_date,photo_name) VALUES
(2,'P001','2026-10-03','Осінній Дніпро'),(2,'P002','2026-10-04','Набережна'),
(7,'P003','2026-11-05','Варшава ввечері'),(8,'P004','2026-12-01','Зимовий Берлін');
COMMIT;
