# Features: switching things off, and the password

Settings > **Features** lists everything that can be switched off as a whole: the Journal, Bridge and Thread tabs, and every tile on the Plan,
Bridge and Thread tabs (safety plan, trigger windows, appointments, contacts, de-escalation, grounding tools, presets, affirmations, recovery,
who I'm doing this for, tasks, sleep, things to raise, session prep, reframing, feedback loops, personal goals, message log, support calendar,
to future me, things I haven't said, people, boundaries). Each is on by default.

## What switching a feature off does (Patch FT1)

- It is **gone from view everywhere**: its tab or its tile (including the More row), its card on Now, and its page in Settings.
- Its **reminders stop**: recovery reminders, appointment reminders, hello reminders (contacts) and trigger-window reminders are cancelled, and the
  home screen Recovery widget empties. A trigger reminder never quotes from, or names someone from, a safety plan or contacts that are off.
- **Nothing is deleted.** Everything saved stays, and switch the feature on again and it is all back, with its reminders.
- Not on the list, on purpose, because they must always be reachable: the **crisis numbers**, the **check-in**, and **Settings**.
- The switches are a single plain setting (`anchor.features.off`, a list of fixed names). Exports and backups of your data are not affected by it.

Not covered: the other home screen widgets (sleep and the like) still show what they showed.

## The password (Patch FT1)

Optional. Set one at the bottom of the Features page.

- It is a password **of its own**, not the phone's passcode (and not Face ID), so someone who knows the phone's passcode still cannot open the page.
- With a password set, **the Features page asks for it** before it opens, and locks again when Anchor is left or the app goes to the background.
  Without it nobody can switch a feature back on.
- The password is stored **only as a salted hash in this phone's Keychain** (PBKDF2 with SHA-256, 120,000 rounds, a random salt), marked this-device-only, so it
  is **never backed up, never synced, and never in an export**. It is not in the data store at all. At least 6 characters.
- Five wrong tries in a row make the page wait half a minute, and each further wrong try doubles the wait, up to an hour. This applies to the recovery code too.

### Recovery code

- Setting a password also gives a **recovery code** (20 letters and digits in five groups, with no 0, O, 1 or I so it cannot be misread), shown once. The sheet
  cannot be closed until "I have kept it somewhere safe" is ticked. It is kept only as a hash as well.
- On the lock screen, **Forgot the password?** takes the recovery code and a new password. A correct code sets the new password and gives a **new** recovery code (the
  old one stops working). **Get a new recovery code** does the same for the same password, while the page is unlocked.
- Passkeys are not used: a passkey needs a server or an associated website to check it against, and Anchor keeps everything on the phone.
- If both the password and the recovery code are lost, the page cannot be opened. The only way back is deleting Anchor and starting again, which also removes what is
  saved on this phone (data synced to iCloud can come back). Reinstalling clears a leftover password on its own, because the Keychain outlives the app but its marker does not.
