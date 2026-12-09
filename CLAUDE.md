# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

A catering quote calculator for Saffron Street Bakery, delivered as a single self-contained file, `index.html` (inline CSS and JS). It must keep working when double-clicked from disk: offline, no build step, no dependencies, no server. Do not add libraries, external fonts or extra files. The users are non-technical bakery staff.

There is no package manager, test suite or linter. To check changes, open `index.html` in a browser. Headless Edge works for scripted checks, for example `msedge --headless --dump-dom <file-url>` on a test copy with an extra `<script>` appended, or `--print-to-pdf` to preview the printed quote.

## Architecture

- **Data and rules** are constants at the top of the `<script>`: the `ITEMS` array (name, price, unit label), `GST_PERCENT`, `DELIVERY_FEE` and `FREE_DELIVERY_FROM`. The item rows are generated from `ITEMS`. The "Delivery is Rs 150, free from Rs 3,000" note in the HTML is hard-coded text and must be edited by hand when those constants change.
- **One `update()` function** recomputes everything on every input event (and on `beforeprint` and `pageshow`). It redraws line amounts, totals, the validation messages and the print quote. Add new behaviour there rather than adding separate listeners.
- **Two views of the same data.** `<main>` is the on-screen form. `<section id="quote">` is the printed quote, hidden on screen. `@media print` hides `main` and shows `#quote`. Items in the quote table are rebuilt by `update()`, and only items with quantity above 0 appear. Totals are shared: both views use `data-total="subtotal|gst|delivery|total"` elements filled from one `values` object.
- **Business rules that are easy to break:**
  - GST is 5% of the subtotal only, and delivery is not taxed.
  - Delivery is Rs 150, "Free" when the subtotal is Rs 3,000 or more, and Rs 0 when the order is empty.
  - Quantities must be whole numbers of 0 or more. A blank counts as 0. An invalid entry is flagged and counted as 0, and the Print button refuses to print until it is fixed. `readQuantity` checks `validity.badInput` because a number input reports `""` for junk text.
  - `money()` uses `Intl.NumberFormat("en-IN")` for Indian commas (1,00,000) and a literal "Rs " prefix. It shows paise only for non-integers (the 5% GST can give .50), so the code does not round GST yet. The bakery rules below say GST is rounded to whole rupees, so the code and these notes need to change together.
- **Customer text safety:** user-entered text goes into the page with `textContent`, never `innerHTML`. The `innerHTML` used to build item rows contains only constants from `ITEMS`.

## Bakery rules (always follow these)

- Saffron Street Bakery is a small bakery and catering business on Saffron Street, Pune. Meena is the owner and head baker. Arjun runs the counter and catering desk.
- Money is always Indian rupees, written "Rs" with Indian commas (Rs 1,00,000). Never use $ or another currency.
- GST is 5% of the subtotal, rounded to whole rupees. Every total a customer sees includes GST.
- Delivery costs Rs 150 per order and is free when the subtotal is Rs 3,000 or more. We deliver Tuesday to Sunday, 10 am to 7 pm.
- We are closed on Mondays: no orders, pick-ups or deliveries. If a customer asks for Monday, offer Tuesday or Sunday instead.
- Cakes need 24 hours' notice.
- Our kitchen uses nuts, wheat and dairy. Never promise that anything is nut-free or allergen-free; ask the customer to speak to Meena.

## Writing to customers

- Warm, short and simple English, no emojis, 8 lines at most.
- Show each item, the GST, the delivery fee and the total in rupees.
- Sign off as: Arjun, Saffron Street Bakery

## Working on the quote page

- `index.html` must stay one file that works by double-clicking, with no internet and nothing to install.
- After any change, check Rohan's order: 4 veg sandwich platters, 40 paneer puffs, 40 chocolate brownies and 4 masala chai flasks must total Rs 7,350 (Rs 6,615 with "Regular customer" ticked).
- When a change works, offer to save a checkpoint with git, with a one-line message that says what changed.
