


import json
import shutil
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

def grab_file_metrics(filepath: Path) -> dict:
    """
    визначення статистики вхідного файла:
    результат: 
        словник
        {data_key: {"orders_cnt": orders_cnt, "total_amount": total_amount}}
        де data_key -- рядок в форматі "YYYY-MM-DD"
    """
    orders_cnt = 0
    total_amount = 0
    file_date = grab_file_date(filepath)
    with filepath.open(encoding="utf-8") as f:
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
    data_key = f"{file_date:%Y-%m-%d}"
    # print(f"{jf.name:<24} {data_key} {orders_cnt:>5} {total_amount:>14,.2f}")
    file_metrics = {data_key: {"orders_cnt": orders_cnt, "total_amount": total_amount}}
    return file_metrics
    # files_dict[data_key] = jf  # зберегти імʼя обробленого файла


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
    # print("\n".join(f.name for f in json_files), "\n")
    print(f"Результат кроку 1:  знайдено {len(json_files)} файлів.\n")

    # Завдання 2. Підсумок дня

    # Відділ продажів хоче бачити, скільки замовлень прийшло за день і на яку суму.
    # Порахуйте для кожного файлу підсумок дня:
    #   дата — з імені файлу, рядком у форматі РРРР-ММ-ДД;
    #   orders_cnt — кількість замовлень у файлі 
    #       (замовлення без суми, де total_amount дорівнює null або ключа немає, не рахуються);
    #   total_amount — сума total_amount цих замовлень 
    #       (сума, записана текстом, рахується як число).

    # print(f"{'file':<24} {'date':<10} {'count':>5} {'amount':^14}")
    # print("-" * 56)
    new_data_dict = {}
    files_dict = {}
    for json_file in json_files:
        orders_cnt = 0
        total_amount = 0
        metrics_dict = grab_file_metrics(json_file)
        new_data_dict.update(metrics_dict)
        data_key:str = next(iter(metrics_dict))  # прочитати дату файла
        files_dict.update({data_key: json_file})  # зберегти імʼя обробленого файла
        # print(f"{jf.name:<24} {data_key} {orders_cnt:>5} {total_amount:>14,.2f}")
    print(f"Результат кроку 2:  оброблено {len(new_data_dict)} файлів. \n")
    # print("\n".join(f"{k}: {v}" for k, v in files_dict.items()))

    # Завдання 3. Звіт
    # Звіт накопичується день за днем, тож новий запуск не повинен стирати вже пораховані дні.
    # Запишіть підсумки днів у файл output/daily_report.json:
    #   ключ — дата, значення — orders_cnt і total_amount цього дня;
    #   дні з наявного звіту лишаються, нові додаються;
    #   якщо звіту ще немає, скрипт створює його разом з папкою output.
    # Отримати на виході.
    #   Файл output/daily_report.json такої будови:
    # {
    #   "2026-10-13": {"orders_cnt": …, "total_amount": …},
    #   "2026-10-12": {"orders_cnt": …, "total_amount": …},
    #   …
    # }

    #   створення каталога звітів, якщо його нема
    output_dir = shop_dir / "output"
    output_dir.mkdir(exist_ok=True)

    #   якщо існує стара версія звіта -- прочитати її
    output_report = output_dir / "daily_report.json"
    if output_report.exists():
        with output_report.open(encoding="utf-8") as f:
            old_data_dict = json.load(f)
    else:
        old_data_dict = {}

    #   залишити з нових даних ті, які відсутні в звіті
    updated_data_dict = {k: v for k, v in new_data_dict.items() 
                        if k not in old_data_dict}
    processed_files = [filename for key_data, filename in files_dict.items()
                       if key_data in updated_data_dict]

    #   якщо є нові дані, то оновити файл-звіт
    if updated_data_dict:
        old_data_dict.update(updated_data_dict)
        with output_report.open("w", encoding="utf-8") as f:
            json.dump(old_data_dict, f, ensure_ascii=False, indent=2)

    print(f"Результат кроку 3:  звіт оновлений {len(updated_data_dict)} файлами.\n")

    # Завдання 4. Перенесення оброблених файлів
    # 
    # Скрипт запускають щоранку, і вчорашні вивантаження не повинні потрапити у звіт удруге.
    # Після запису звіту перенесіть оброблені файли з incoming у папку processed (якщо папки немає, скрипт її створює).
    # Якщо в incoming немає файлів *.jsonl, скрипт виводить Нових файлів немає, а звіт не змінюється.
    # Перевірте конвеєр двома запусками:
    #   спершу з пʼятьма файлами за 12–16 жовтня в incoming,
    #   потім — додавши туди файл за 17 жовтня.
    # Після другого запуску:
    #   у output/daily_report.json — 6 днів, з 12 по 17 жовтня;
    #   папка incoming порожня;
    #   у processed — 6 файлів.

    #   створення каталога оброблених файлів
    processed_dir = shop_dir / "processed"
    processed_dir.mkdir(exist_ok=True)

    #   перенесення файлів з каталога incoming до processed
    for filename in processed_files:
        print(f"{filename.name=}")
        shutil.move(filename, processed_dir / filename.name)

    if processed_files:
        print(f"Результат кроку 4:  перенесено {len(processed_files)} файлів.")
    else:
        print("Результат кроку 4:  нових файлів немає.")


