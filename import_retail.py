"""Build a new local database from the UCI Online Retail zip archive."""
import sqlite3
import sys
import zipfile
from pathlib import Path
from io import BytesIO
from openpyxl import load_workbook

def records(sheet):
    for invoice, code, product, qty, date, price, customer, country in sheet.iter_rows(min_row=2, values_only=True):
        yield invoice, code, product, qty, date.strftime('%d-%m-%Y %H:%M'), price, customer, country

if __name__ == '__main__':
    with zipfile.ZipFile(sys.argv[1]) as archive:
        workbook = load_workbook(BytesIO(archive.read('Online Retail.xlsx')), read_only=True, data_only=True)
    db = Path('retail_sales.db')
    db.touch(exist_ok=False)
    with sqlite3.connect(db) as conn:
        conn.execute('CREATE TABLE online_retail (InvoiceNo TEXT, StockCode TEXT, Description TEXT, Quantity INTEGER, InvoiceDate TEXT, UnitPrice REAL, CustomerID INTEGER, Country TEXT)')
        conn.executemany('INSERT INTO online_retail VALUES (?,?,?,?,?,?,?,?)', records(workbook.active))
        print(conn.execute('SELECT COUNT(*) FROM online_retail').fetchone())
    conn.close()
    workbook.close()
