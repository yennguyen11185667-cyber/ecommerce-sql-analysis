"""Create a SYNTHETIC online-shop database (SQLite). No real customer or company data is used."""
from pathlib import Path
import sqlite3

import numpy as np
import pandas as pd

ROOT = Path(__file__).resolve().parents[1]
SEED = 7
N_CUSTOMERS = 6000
START, END = pd.Timestamp("2025-01-01"), pd.Timestamp("2025-12-31")
CHANNELS = ["organic", "paid_social", "paid_search", "affiliate"]
CATS = {"Skincare": (120, 520), "Home": (90, 900), "Fashion": (110, 650),
        "Electronics": (250, 2600), "Snacks": (30, 180)}


def main() -> None:
    rng = np.random.default_rng(SEED)
    days = (END - START).days + 1

    products = []
    for cat, (lo, hi) in CATS.items():
        for i in range(1, 17):
            price = int(np.exp(rng.uniform(np.log(lo), np.log(hi)))) * 1000
            products.append((len(products) + 1, f"{cat} item {i:02d}", cat, price,
                             int(price * rng.uniform(0.45, 0.75))))
    products = pd.DataFrame(products, columns=["product_id", "product_name", "category", "price", "unit_cost"])
    popularity = rng.pareto(1.3, len(products)) + 0.15
    popularity /= popularity.sum()

    channel = rng.choice(CHANNELS, N_CUSTOMERS, p=[0.34, 0.31, 0.21, 0.14])
    first_day = np.sort(rng.integers(0, days, N_CUSTOMERS))
    repeat = pd.Series(channel).map({"organic": 1.9, "paid_search": 1.4, "affiliate": 0.9,
                                     "paid_social": 0.7}).to_numpy()
    customers = pd.DataFrame({
        "customer_id": np.arange(1, N_CUSTOMERS + 1),
        "signup_date": (START + pd.to_timedelta(first_day, "D")).strftime("%Y-%m-%d"),
        "channel": channel,
        "region": rng.choice(["North", "Central", "South"], N_CUSTOMERS, p=[0.37, 0.18, 0.45]),
    })

    orders, items = [], []
    for c in range(N_CUSTOMERS):
        lam = repeat[c] * rng.gamma(1.0, 1.0)
        gaps = np.cumsum(rng.exponential(55, rng.poisson(lam)) + 3).astype(int)
        for d in [first_day[c], *(first_day[c] + gaps)]:
            if d >= days:
                break
            pay = rng.choice(["cod", "e_wallet", "card"], p=[0.46, 0.36, 0.18])
            p_cancel, p_return = (0.12, 0.07) if pay == "cod" else (0.04, 0.04)
            u = rng.random()
            status = "cancelled" if u < p_cancel else "returned" if u < p_cancel + p_return else "completed"
            oid = len(orders) + 1
            orders.append((oid, c + 1, (START + pd.Timedelta(days=int(d))).strftime("%Y-%m-%d"), pay, status))
            for pid in rng.choice(len(products), rng.choice([1, 2, 3], p=[0.62, 0.27, 0.11]),
                                  replace=False, p=popularity):
                items.append((oid, pid + 1, int(rng.choice([1, 2, 3], p=[0.78, 0.17, 0.05])),
                              int(products.price[pid])))
    orders = pd.DataFrame(orders, columns=["order_id", "customer_id", "order_date", "payment_method", "status"])
    items = pd.DataFrame(items, columns=["order_id", "product_id", "quantity", "unit_price"])

    cost = {"paid_social": 95_000, "paid_search": 120_000, "affiliate": 60_000}
    new = customers.assign(month=customers.signup_date.str[:7]).groupby(["month", "channel"]).size()
    spend = pd.DataFrame([(m, ch, int(n * cost[ch] * rng.uniform(0.85, 1.15)))
                          for (m, ch), n in new.items() if ch in cost],
                         columns=["month", "channel", "spend"])

    db = ROOT / "data" / "shop.db"
    db.unlink(missing_ok=True)
    con = sqlite3.connect(db)
    con.executescript("""
        CREATE TABLE customers (customer_id INTEGER PRIMARY KEY, signup_date TEXT, channel TEXT, region TEXT);
        CREATE TABLE products  (product_id INTEGER PRIMARY KEY, product_name TEXT, category TEXT, price INTEGER, unit_cost INTEGER);
        CREATE TABLE orders    (order_id INTEGER PRIMARY KEY, customer_id INTEGER REFERENCES customers, order_date TEXT, payment_method TEXT, status TEXT);
        CREATE TABLE order_items (order_id INTEGER REFERENCES orders, product_id INTEGER REFERENCES products, quantity INTEGER, unit_price INTEGER, PRIMARY KEY (order_id, product_id));
        CREATE TABLE marketing_spend (month TEXT, channel TEXT, spend INTEGER, PRIMARY KEY (month, channel));
    """)
    for name, t in dict(customers=customers, products=products, orders=orders,
                        order_items=items, marketing_spend=spend).items():
        t.to_sql(name, con, if_exists="append", index=False)
        print(f"{name}: {len(t):,} rows")
    con.commit(); con.close()


if __name__ == "__main__":
    main()
