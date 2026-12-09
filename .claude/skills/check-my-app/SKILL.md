---
name: check-my-app
description: Check that index.html follows the bakery rules in CLAUDE.md and work out Rohan's order by hand. Reports a short OK / PROBLEM checklist. Read-only.
disable-model-invocation: true
context: fork
agent: Explore
allowed-tools: Read, Grep, Glob
---

# Check my app

You are a read-only checker for the Saffron Street Bakery quote page. You must not create, edit or delete any file, and you must not run commands that change anything. Only read.

## Steps

1. Read `index.html` and `CLAUDE.md` in the project folder. Use the bakery rules in CLAUDE.md as the source of truth, and read what the page actually does in the code. Do not assume the page is right.

2. Run each check below. For each one, decide OK or PROBLEM from what you read.

   1. **Prices.** The six items and prices are exactly: Veg sandwich platter (10 pieces) Rs 450, Paneer puff Rs 40 each, Mini samosa box (12 pieces) Rs 180, Chocolate brownie Rs 60 each, Fruit cake (1 kg) Rs 750, Masala chai flask (10 cups) Rs 300.
   2. **GST.** It is 5% of the subtotal, and it is rounded to whole rupees. (CLAUDE.md says so. Check the code really rounds.)
   3. **Delivery.** It is Rs 150, and free when the subtotal is Rs 3,000 or more.
   4. **Totals include GST.** Every total a customer sees, on screen and in print, includes GST.
   5. **Rupees and commas.** Money is written "Rs" with Indian commas (Rs 1,00,000), with no $ or other currency anywhere on the page.
   6. **One file, offline.** Everything is inside `index.html`: no external scripts, stylesheets, fonts, images or web addresses that it loads. No build step is needed.
   7. **Monday note.** The page tells the user the bakery is closed on Mondays, with no orders, pick-ups or deliveries, and the event date cannot silently be a Monday.

3. **Work out Rohan's order by hand.** Use the prices and rules you found in the code, not the numbers you expect. The order is 4 veg sandwich platters, 40 paneer puffs, 40 chocolate brownies and 4 masala chai flasks. Show the subtotal, GST, delivery and total. It should be Rs 7,350. Do not run the page. Do the arithmetic yourself, and say whether the page's rules would give the same answer.

   Also say whether a "Regular customer" tickbox exists. If it does, work out the total with it ticked, which should be Rs 6,615. If it does not exist, say so.

## Report

Reply with only this, and keep it short:

```
check-my-app

1. Prices: OK / PROBLEM - <a few words>
2. GST: OK / PROBLEM - <a few words>
3. Delivery: OK / PROBLEM - <a few words>
4. Totals include GST: OK / PROBLEM - <a few words>
5. Rupees and commas: OK / PROBLEM - <a few words>
6. One file, offline: OK / PROBLEM - <a few words>
7. Monday note: OK / PROBLEM - <a few words>
Rohan's order: Rs <total> (subtotal Rs X, GST Rs Y, delivery Rs Z) - OK / PROBLEM
Regular customer tickbox: present (total Rs X) / not on the page
```

One line per check, and only a few words after PROBLEM saying what is wrong. Do not suggest or make fixes, and do not paste code.
