


import json
from pathlib import Path
from datetime import datetime


def grab_file_date(path: Path) -> datetime.date:
    # orders_yyyy-mm-dd.json -> yyyy-mm-dd
    date_str = path.stem.removeprefix("orders_")
    try:
        file_date = datetime.strptime(date_str, "%Y-%m-%d").date()
    except ValueError as ex:
        print(f"error date recognition, {date_str=}")
        file_date = None
    return file_date

if __name__ == "__main__":

    # Завдання 1. Читання файлів

    # За ніч у incoming можуть накопичитися вивантаження за різні дні,
    # і скрипт має обробити всі по черзі.
    # Знайдіть усі файли *.jsonl у папці incoming
    # і обробляйте їх від найдавнішої дати до найновішої.


    shop_dir = Path("practice_08")
    incoming_dir = shop_dir / "incoming"
    json_files = sorted(incoming_dir.glob("orders_*.jsonl"), 
                        key=grab_file_date#, reverse=True
                        )
    print("\n".join(f.name for f in json_files))

    # Завдання 2. Підсумок дня

    # Відділ продажів хоче бачити, скільки замовлень прийшло за день і на яку суму.
    # Порахуйте для кожного файлу підсумок дня:
    #   дата — з імені файлу, рядком у форматі РРРР-ММ-ДД;
    #   orders_cnt — кількість замовлень у файлі 
    #       (замовлення без суми, де total_amount дорівнює null або ключа немає, не рахуються);
    #   total_amount — сума total_amount цих замовлень 
    #       (сума, записана текстом, рахується як число).

    print(f"{'file':<24} {'date':<10} {'count':>5} {'amount':^14}")
    print("-" * 56)
    for jf in json_files:
        orders_cnt = 0
        total_amount = 0
        file_date = grab_file_date(jf)
        with jf.open(encoding="utf-8") as f:
            for line in f:
                line = line.strip()
                order_dict = json.loads(line)
                order_total = order_dict.get("total_amount")
                if order_total is None:
                    continue
                if isinstance(order_total, str):
                    order_total = float(order_total)
                try:
                    order_total = round(order_total, 2)
                except ValueError as ex:
                    print("Numeric error: {order_total=}")
                    continue
                orders_cnt = orders_cnt + 1
                total_amount = total_amount + order_total
        print(f"{jf.name:<24} {file_date:%Y-%m-%d} {orders_cnt:>5} {total_amount:>14,.2f}")

    # Завдання 3. Звіт

    # Звіт накопичується день за днем, тож новий запуск не повинен стирати вже пораховані дні.
    # Запишіть підсумки днів у файл output/daily_report.json:
    #   ключ — дата, значення — orders_cnt і total_amount цього дня;
    #   дні з наявного звіту лишаються, нові додаються;
    #   якщо звіту ще немає, скрипт створює його разом з папкою output.
    # Отримати на виході.
    #   Файл output/daily_report.json такої будови:
    # {
    #   "2026-10-12": {"orders_cnt": …, "total_amount": …},
    #   "2026-10-13": {"orders_cnt": …, "total_amount": …},
    #   …
    # }

    output_dir = shop_dir / "output"


