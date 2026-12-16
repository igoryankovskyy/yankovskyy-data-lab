
SET TIME ZONE 'UTC';


-- Завдання 1. Джерело трафіку як колонка

-- Маркетологам незручно щоразу витягувати джерело трафіку з jsonb,
-- тож зробіть для них представлення, де джерело — звичайна колонка.

-- Створіть у 02_views.sql представлення events_flat над site_events з колонками:
-- event_id, user_id, event_type, event_time, product_id — без змін;
-- source — properties ->> 'source'.

-- Напишіть запит до events_flat, який повертає source і events_cnt 
-- кількість подій кожного джерела.
-- Відсортуйте від найбільшої кількості до найменшої.

-- Виконайте цей запит ще раз з EXPLAIN і в коментарі під планом запишіть,
-- яку таблицю насправді читає база: events_flat чи site_events.

-- Cтворення представлення events_flat
create view events_flat as 
select 
    event_id,
    user_id, 
    event_type, 
    event_time, 
    product_id,
    properties ->> 'source' as "source"
from site_events;

-- Запит до представлення events_flat
select 
    source, count(*) as events_cnt 
from events_flat
group by source
order by events_cnt desc;

-- Аналіз плана виконання
explain analyze
select 
    source, count(*) as events_cnt 
from events_flat
group by source
order by events_cnt desc;

-- Коментар: нижній вузол виконує команду Seq Scan on site_events,
-- тобто запит звертається до базової таблиці site_events


-- Завдання 2. Події за днями

-- Продуктова команда щодня дивиться,
-- скільки подій кожного типу відбулося на сайті,
-- тож зробіть для неї представлення з денною статистикою.

-- Створіть у 02_views.sql представлення daily_events над site_events з колонками:
-- event_date — event_time::date;
-- event_type — без змін;
-- events_cnt — кількість подій цього типу за день.

-- Напишіть запит до daily_events,
-- який повертає event_date, event_type і events_cnt з 28 по 30 листопада 2025 року включно.
-- Відсортуйте за датою, а в межах дня — за типом події.

-- Створення представлення daily_events
create view daily_events as 
select 
    event_time::date as event_date,
    event_type,
    count(*) as events_cnt
from site_events
group by  event_type, event_time::date;

-- Запит до представлення daily_events
select *
from  daily_events
where event_date >= '2025-11-28'
    and event_date < '2025-12-01'
order by event_date, event_type;

--  Ааліз плана виконання
explain ANALYZE
select *
from  daily_events
where event_date >= '2025-11-28'
    and event_date < '2025-12-01'
order by event_date, event_type;

-- Коментар:  нижній вузол виконує команду Sec Scan на таблиці site_events,
-- тобто запит виконується над базововю таблицею.