---
name: write-release-notes
description: Write short, plain-English release notes for Meena covering quote page changes saved in the last 7 days, and check that Rohan's order still totals Rs 7,350.
disable-model-invocation: true
allowed-tools: Bash(git log:*), Bash(git show:*), Bash(git diff:*), Read, Grep
---

# Write release notes for Meena

Meena is the owner and head baker. She is not technical. Write for her, in plain words.

## Steps

1. **Find the save points.** Run `git log --since="7 days ago" --reverse --date=short --pretty=format:"%h %ad %s"` in the project folder.
   - If this is not a git repository, or there are no commits in the last 7 days, say so in one line and stop. Do not run `git init` or make a commit yourself. You may offer to save a checkpoint.
   - If a commit message is unclear, run `git show --stat <hash>` and `git show <hash> -- index.html` to see what actually changed.

2. **Check Rohan's order.** The total must be Rs 7,350: 4 veg sandwich platters, 40 paneer puffs, 40 chocolate brownies and 4 masala chai flasks.
   - Use the current `index.html`. Do not edit it. Make a test copy in the scratchpad folder with a script appended that sets quantities and reads the total. Run it with headless Edge (`msedge --headless --dump-dom <file-url>`). The method is described in CLAUDE.md.
   - Quantities go in the inputs with ids `qty0` to `qty5`, in the order the items appear on the page. Read the "Total to pay" text, the element with `data-total="total"`.
   - If a "Regular customer" tickbox exists, also tick it and check that the total is Rs 6,615. If the tickbox does not exist yet, say so in one line instead of failing the check.
   - Report the actual total you saw, not what you expected.

3. **Write the notes**, using the format below.

## Format

```
Quote page update, <first date> to <last date>

- <one line per change>
- <one line per change>

Rohan's order: still Rs 7,350. (or: now Rs X, not Rs 7,350. Needs fixing.)
```

## Rules for the lines

- One line per change, in plain words about what Meena or Arjun will see or do on the quote page. For example "Printed quotes now show GST rounded to whole rupees." Do not mention code, files, commit hashes or technical terms.
- Merge save points that are the same change into one line. Leave out changes that do not affect the page, such as notes files or the skill itself.
- Money is Rs with Indian commas. No emojis.
- Keep it short. If a change might affect prices or totals, say so clearly.
- Show the notes in the reply. Do not create a file or send anything anywhere.
