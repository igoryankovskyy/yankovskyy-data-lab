

SET TIME ZONE 'UTC';


-- Завдання 1. Історія дій користувача
-- Служба підтримки відкриває хронологію дій клієнта, 
-- який скаржиться на зниклий кошик, і чекає на неї надто довго.

-- Напишіть у 02_indexes.sql запит до site_events,
-- який повертає event_id, event_type, event_time, product_id
-- усіх подій користувача з user_id = 1234.
-- Відсортуйте від найдавнішої події до найновішої.

-- Виконайте цей запит з EXPLAIN ANALYZE
-- і під планом запишіть у коментарі,
-- чи читає база всю таблицю, тобто чи є в плані Seq Scan
-- (зокрема Parallel Seq Scan): так чи ні.

-- Створіть індекс site_events_user_id_idx — B-tree на user_id
-- — і знову виконайте запит з EXPLAIN ANALYZE
-- з таким самим коментарем під планом.


explain analyze 
select 
    event_id, event_type, event_time, product_id
from site_events
where user_id = 1234
order by event_time;

-- ПЛАН ВИКОНАННЯ:

-- Gather Merge  (cost=10756.32..10767.97 rows=100 width=30) (actual time=10.779..12.566 rows=91.00 loops=1)
--   Workers Planned: 2
--   Workers Launched: 2
--   Buffers: shared hit=7225
--   ->  Sort  (cost=9756.30..9756.40 rows=42 width=30) (actual time=7.957..7.959 rows=30.33 loops=3)
--         Sort Key: event_time
--         Sort Method: quicksort  Memory: 26kB
--         Buffers: shared hit=7225
--         Worker 0:  Sort Method: quicksort  Memory: 26kB
--         Worker 1:  Sort Method: quicksort  Memory: 26kB
--         ->  Parallel Seq Scan on site_events  (cost=0.00..9755.17 rows=42 width=30) (actual time=0.260..7.888 rows=30.33 loops=3)
--               Filter: (user_id = 1234)
--               Rows Removed by Filter: 166636
--               Buffers: shared hit=7151
-- Planning Time: 0.130 ms
-- Execution Time: 12.601 ms

-- Коментар:
-- так, вузол нижнього рівня викликає операцію Seq Scan з паралельним виконання в два потока.

-- Створення індексу:
create index site_events_user_id_idx on site_events (user_id);
-- create index site_events_user_id_idx on site_events using b-tree (user_id); -- та сама команда с явним зазначенням типу індекса 



-- НОВИЙ ПЛАН ВИКОНАННЯ:

-- Sort  (cost=374.29..374.54 rows=100 width=30) (actual time=0.399..0.402 rows=91.00 loops=1)
--   Sort Key: event_time
--   Sort Method: quicksort  Memory: 29kB
--   Buffers: shared hit=92 read=3
--   ->  Bitmap Heap Scan on site_events  (cost=5.20..370.97 rows=100 width=30) (actual time=0.137..0.372 rows=91.00 loops=1)
--         Recheck Cond: (user_id = 1234)
--         Heap Blocks: exact=89
--         Buffers: shared hit=89 read=3
--         ->  Bitmap Index Scan on site_events_user_id_idx  (cost=0.00..5.17 rows=100 width=0) (actual time=0.122..0.122 rows=91.00 loops=1)
--               Index Cond: (user_id = 1234)
--               Index Searches: 1
--               Buffers: shared read=3
-- Planning:
--   Buffers: shared hit=117
-- Planning Time: 0.208 ms
-- Execution Time: 0.418 ms
-- КОММЕНТАР:

-- вузол нижнього рінвя використав новий індекс, команда Bitmap Index Scan
-- час виконання = 0.4 мс, шо в 300 разів швидше



-- Завдання 2. Останні помилки оплати

-- Команда платежів на екрані моніторингу постійно оновлює 30 найсвіжіших помилок оплати.

-- Напишіть запит до site_events,
-- який повертає event_id, user_id, event_time 30 найновіших подій типу payment_failed.
-- Відсортуйте від найновішої події до найдавнішої.

-- Виконайте цей запит з EXPLAIN ANALYZE і під планом запишіть у коментарі,
-- чи є в плані вузол Sort: так чи ні.

-- Створіть складений індекс site_events_type_time_idx на (event_type, event_time)
-- і знову виконайте запит з EXPLAIN ANALYZE з таким самим коментарем під планом.

EXPLAIN ANALYZE
select event_id, user_id, event_time
from site_events
where event_type = 'payment_failed'
order by event_time desc;

-- ПЛАН ВИКОНАННЯ:

-- Limit  (cost=10936.50..10940.11 rows=31 width=20) (actual time=10.273..11.763 rows=31.00 loops=1)
--   Buffers: shared hit=7225
--   ->  Gather Merge  (cost=10936.50..12638.77 rows=14616 width=20) (actual time=10.273..11.760 rows=31.00 loops=1)
--         Workers Planned: 2
--         Workers Launched: 2
--         Buffers: shared hit=7225
--         ->  Sort  (cost=9936.47..9951.70 rows=6090 width=20) (actual time=7.987..7.988 rows=24.00 loops=3)
--               Sort Key: event_time DESC
--               Sort Method: top-N heapsort  Memory: 29kB
--               Buffers: shared hit=7225
--               Worker 0:  Sort Method: top-N heapsort  Memory: 29kB
--               Worker 1:  Sort Method: top-N heapsort  Memory: 29kB
--               ->  Parallel Seq Scan on site_events  (cost=0.00..9755.17 rows=6090 width=20) (actual time=0.007..7.436 rows=5034.67 loops=3)
--                     Filter: (event_type = 'payment_failed'::text)
--                     Rows Removed by Filter: 161632
--                     Buffers: shared hit=7151
-- Planning Time: 0.055 ms
-- Execution Time: 11.778 ms

-- КОМЕНТАР:  так, другий від низу вузол виконує команду Sort 

-- Складений індекс на дві колонки (event_type, event_time)
create index site_events_type_time_idx on site_events (event_type, event_time);

-- Новий план виконання:

-- Limit  (cost=0.42..50.61 rows=31 width=20) (actual time=0.075..0.110 rows=31.00 loops=1)
--   Buffers: shared hit=17
--   ->  Index Scan Backward using site_events_type_time_idx on site_events  (cost=0.42..23663.94 rows=14617 width=20) (actual time=0.074..0.104 rows=31.00 loops=1)
--         Index Cond: (event_type = 'payment_failed'::text)
--         Index Searches: 1
--         Buffers: shared hit=17
-- Planning Time: 0.102 ms
-- Execution Time: 0.128 ms

-- КОМЕНТАР:
-- план не має вузла Sort
-- запит виконався через новий індекс
-- час виконання зменшився майже в 100 разів


-- Завдання 3. Події за один день

-- Аналітик щодня вибирає події за конкретну дату,
-- і його запит читає всю таблицю навіть після появи індексу на часі події.

-- Створіть індекс site_events_event_time_idx — B-tree на event_time.

-- Напишіть два запити до site_events,
-- які повертають event_id, user_id, event_type, event_time подій 28 листопада 2025 року,
-- і виконайте кожен з EXPLAIN ANALYZE:
-- перший відбирає дату умовою date(event_time) = '2025-11-28';
-- другий повертає ті самі рядки умовою на саму колонку event_time, без функції над нею.

-- Під кожним планом запишіть у коментарі, у якому рядку плану стоїть умова на дату: Filter чи Index Cond.

explain analyze
select event_id, user_id, event_type, event_time
from site_events
where event_time >= '2025-11-28' and event_time < '2025-11-29';

-- План виконання без індекса
-- Gather  (cost=1000.00..11410.30 rows=1343 width=30) (actual time=10.401..13.294 rows=1372.00 loops=1)
--   Workers Planned: 2
--   Workers Launched: 2
--   Buffers: shared hit=7151
--   ->  Parallel Seq Scan on site_events  (cost=0.00..10276.00 rows=560 width=30) (actual time=7.839..8.545 rows=457.33 loops=3)
--         Filter: ((event_time >= '2025-11-28 00:00:00'::timestamp without time zone) AND (event_time < '2025-11-29 00:00:00'::timestamp without time zone))
--         Rows Removed by Filter: 166209
--         Buffers: shared hit=7151
-- Planning:
--   Buffers: shared hit=8 dirtied=1
-- Planning Time: 0.224 ms
-- Execution Time: 13.361 ms

-- Коментар: умова на дату є в рядку Filter вузла Parallel Seq Scan

-- Створення індексу для колонки event_time:
create index site_events_event_time_idx on site_events (event_time);

-- План виконання з новим індексом без функції дати:

-- Index Scan using site_events_event_time_idx on site_events  (cost=0.42..66.28 rows=1343 width=30) (actual time=0.051..0.427 rows=1372.00 loops=1)
--   Index Cond: ((event_time >= '2025-11-28 00:00:00'::timestamp without time zone) AND (event_time < '2025-11-29 00:00:00'::timestamp without time zone))
--   Index Searches: 1
--   Buffers: shared hit=23 read=7
-- Planning:
--   Buffers: shared hit=16 read=1
-- Planning Time: 0.325 ms
-- Execution Time: 0.587 ms

-- Коментар: умова на дату стоїть в рядку Index Cond

--  Запит через функцію дати
explain analyze
select event_id, user_id, event_type, event_time
from site_events
where date(event_time) = '2025-11-28';

-- План виконанння:

-- Gather  (cost=1000.00..11526.00 rows=2500 width=30) (actual time=12.935..15.661 rows=1372.00 loops=1)
--   Workers Planned: 2
--   Workers Launched: 2
--   Buffers: shared hit=7151
--   ->  Parallel Seq Scan on site_events  (cost=0.00..10276.00 rows=1042 width=30) (actual time=10.310..11.195 rows=457.33 loops=3)
--         Filter: (date(event_time) = '2025-11-28'::date)
--         Rows Removed by Filter: 166209
--         Buffers: shared hit=7151
-- Planning Time: 0.111 ms
-- Execution Time: 15.732 ms

-- Коментар:
-- умова на дату стоїть в рядку Filter
-- час виконання в 30 разів повільніший 


-- Завдання 4. Компактний індекс на часі

-- Адміністратор бази шукає, чим замінити великий індекс на часі події в журналі,
-- який записується в порядку часу.

-- Створіть BRIN-індекс site_events_event_time_brin на event_time.

-- Напишіть запит, який одним рядком повертає розміри двох індексів у зручних одиницях (kB, MB):
-- btree_size — розмір site_events_event_time_idx із завдання 3;
-- brin_size — розмір site_events_event_time_brin.
-- Під запитом запишіть у коментарі, який індекс менший: B-tree чи BRIN.

create index site_events_event_time_brin on site_events using brin(event_time);

select 
    pg_size_pretty(pg_relation_size('site_events_event_time_idx')) as btree_size,
    pg_size_pretty(pg_relation_size('site_events_event_time_brin')) as brin_size;

-- Коментар 
-- розмір дефолтного індекса на B-Tree = 11 Mb, розмір BRIN індекса = 24 kb


-- -- Завдання 5. Пошук за кампанією

-- Маркетинг оцінює email-кампанію Black Friday і регулярно вибирає її події з журналу.

-- Напишіть запит до site_events,
-- який повертає event_id, user_id, event_type, event_time подій,
-- у яких properties містить пару "campaign": "black_friday".

-- Виконайте цей запит з EXPLAIN ANALYZE і під планом запишіть у коментарі,
-- чи читає база всю таблицю, тобто чи є в плані Seq Scan: так чи ні.

-- Створіть індекс site_events_properties_idx — GIN на properties
-- знову виконайте запит з EXPLAIN ANALYZE з таким самим коментарем під планом.

-- ℹ️ Підказка. GIN-індекс на jsonb обслуговує оператор перевірки вмісту документа @>,
-- а не витягування значення ключа через ->>. 

EXPLAIN ANALYZE
select event_id, user_id, event_type, event_time, properties
from site_events
where properties @> '{"campaign": "black_friday"}';

-- План виконання:

-- Gather  (cost=1000.00..10845.17 rows=900 width=77) (actual time=0.322..14.055 rows=798.00 loops=1)
--   Workers Planned: 2
--   Workers Launched: 2
--   Buffers: shared hit=7151
--   ->  Parallel Seq Scan on site_events  (cost=0.00..9755.17 rows=375 width=77) (actual time=7.299..11.434 rows=266.00 loops=3)
--         Filter: (properties @> '{"campaign": "black_friday"}'::jsonb)
--         Rows Removed by Filter: 166401
--         Buffers: shared hit=7151
-- Planning:
--   Buffers: shared hit=99
-- Planning Time: 0.133 ms
-- Execution Time: 14.094 ms

-- Коментар: так, вузол нижнього рівня виконує команду Parallel Seq Scan (читає всю таблицю)

create index site_events_properties_idx on site_events using GIN (properties);

-- новий план виконання:

-- Bitmap Heap Scan on site_events  (cost=190.89..2715.64 rows=900 width=77) (actual time=3.456..4.020 rows=798.00 loops=1)
--   Recheck Cond: (properties @> '{"campaign": "black_friday"}'::jsonb)
--   Heap Blocks: exact=137
--   Buffers: shared hit=146
--   ->  Bitmap Index Scan on site_events_properties_idx  (cost=0.00..190.67 rows=900 width=0) (actual time=3.392..3.393 rows=798.00 loops=1)
--         Index Cond: (properties @> '{"campaign": "black_friday"}'::jsonb)
--         Index Searches: 1
--         Buffers: shared hit=9
-- Planning:
--   Buffers: shared hit=31
-- Planning Time: 0.359 ms
-- Execution Time: 4.075 ms

-- Коментар:
-- вузол нижнього рівня виконує команду Bitmap Index Scan на новому індексі
-- умова на рекламну кампанію входить в рядок Index Cond
-- час виконання іменшився з 14 сек до 4 сек (в 3.5 рази швидше)


