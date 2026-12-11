

SET TIME ZONE 'UTC';


-- Завдання 6. Партиціювання за кварталами


-- Завдання 6.1. Таблиця за кварталами

-- Журнал постійно росте, тому команда переносить події в таблицю, поділену на квартали.

-- Створіть у 03_partitions.sql таблицю events_by_quarter,
-- партиційовану за діапазоном event_time:
-- -- колонки й типи ті самі, що в site_events; первинний ключ — (event_id, event_time);
-- -- партиції events_2025_q1, events_2025_q2, events_2025_q3, events_2025_q4 — по одній на квартал 2025 року: від першого дня кварталу включно до першого дня наступного кварталу не включно (у events_2025_q4 — до 2026-01-01).

-- Перенесіть у events_by_quarter усі події з site_events.

-- Напишіть запит до events_by_quarter,
-- який повертає partition_name — назву партиції
-- і events_cnt — кількість подій у ній.
-- Відсортуйте за partition_name.

-- БАТЬКІВСЬКА ТАБЛИЦЯ
CREATE TABLE public.events_by_quarter (
    event_id   bigint    Not NULL,
    user_id    integer   NOT NULL,
    event_type text      NOT NULL,
    event_time timestamp NOT NULL,
    product_id integer   NOT NULL,
    properties jsonb     NOT NULL,
    PRIMARY KEY (event_id, event_time)
) PARTITION BY RANGE (event_time);

-- таблиця з ДЕФОЛТНОЮ партицією
CREATE TABLE public.events_default_quarter 
PARTITION OF public.events_by_quarter DEFAULT;

-- партиції ПО КВАРТАЛАХ 2025 року
CREATE TABLE public.events_2025_q1 
PARTITION OF public.events_by_quarter for values from ('2025-01-01') TO ('2025-04-01');

CREATE TABLE public.events_2025_q2 
PARTITION OF public.events_by_quarter for values from ('2025-04-01') TO ('2025-07-01');

CREATE TABLE public.events_2025_q3 
PARTITION OF public.events_by_quarter for values from ('2025-07-01') TO ('2025-10-01');

CREATE TABLE public.events_2025_q4 
PARTITION OF public.events_by_quarter for values from ('2025-10-01') TO ('2026-01-01');

-- перенесення даних в партиційовану таблицю
insert into public.events_by_quarter
select * from public.site_events;

-- список ПАРТИЦІЙ
SELECT tableoid::regclass AS partition_name, count(*) AS events_cnt
FROM public.events_by_quarter
GROUP BY partition_name
ORDER BY partition_name;

-- Результат:
-- partition_name events_cnt
-- events_2025_q1	123428
-- events_2025_q2	124800
-- events_2025_q3	126172
-- events_2025_q4	125600


-- Завдання 6.2. Відсікання партицій

-- Звіт за типами подій за один місяць має читати лише партицію свого кварталу, а не весь рік.

-- Напишіть два запити до events_by_quarter,
-- які повертають event_type і events_cnt
-- — кількість подій кожного типу,
-- і виконайте кожен з EXPLAIN ANALYZE:
-- перший — за березень 2025 року, умовою на саму колонку event_time, без функції над нею;
-- другий — за весь час, без умови на event_time.

-- Під кожним планом запишіть у коментарі, скільки різних партицій events_2025_… є в плані.

explain ANALYZE
select event_type, count(*) as events_cnt
from public.events_by_quarter
where event_time >= '2025-03-01' and event_time < '2025-04-01'
group by event_type
order by event_type;

-- Коментар:
-- у плані є лише одна партиція events_2025_q1


explain ANALYZE
select event_type, count(*) as events_cnt
from public.events_by_quarter
group by event_type
order by event_type;

-- Коментар:
-- у плані є пʼять партицій (дефолтна + чотири квартала 2025 року)

