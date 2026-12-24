---
title: GlassTech — Privacy Policy
---

# GlassTech privacy policy

_Last updated: 24 December 2026_

GlassTech is a free, open-source desktop theme for KDE Plasma 6. It runs entirely on your own computer.
This policy explains what the Agenda widget does with calendar data. The rest of GlassTech handles no personal data.

## What the Agenda widget accesses

If you choose **Sign in with Google**, GlassTech asks Google for one permission:
`https://www.googleapis.com/auth/calendar.readonly` ("See and download any calendar you can access using your
Google Calendar"). It uses it only to read the events of your next 7 days from the calendars you have selected in
Google Calendar, and to show their time and title on your desktop. It never creates, changes or deletes anything.

If you choose **Calendar link**, GlassTech downloads the private iCal (`.ics`) address you paste and shows the same
information. No sign-in is involved.

## Where your data goes

- **Nowhere but your computer.** GlassTech has no server. Your computer talks directly to Google (or to the
  address of your calendar link). The developer never receives, sees or stores your calendar data, your sign-in
  or your link.
- By default, GlassTech saves your Google refresh token or private calendar link in your desktop’s secret
  store (KDE Wallet / Secret Service). If the secret store is unavailable or cannot save the credential,
  GlassTech saves it in an unencrypted file under `~/.config/glasstech/` with permissions set to `0600`
  (only your user account can read and write it under normal Linux permissions).
- You can also choose this file storage explicitly with `glasstech-gcal storage file`, for example if you
  log in automatically. Run `glasstech-gcal storage wallet` to switch back to the desktop’s secret store.
- The events shown are cached in `~/.cache/glasstech/gcal.json` on your computer so the widget can show them
  quickly. They are replaced on every refresh and deleted when you disconnect.
- No analytics, no tracking, no advertising, and nothing is shared with or sold to anyone.

## Google API Services User Data Policy

GlassTech's use and transfer of information received from Google APIs adheres to the
[Google API Services User Data Policy](https://developers.google.com/terms/api-services-user-data-policy),
including the Limited Use requirements. Data from Google is used only to show your own upcoming events to you
on your own screen, and it is not transferred to anyone.

## Removing access

- Right-click the Agenda widget → **Disconnect calendar**, or run `glasstech-gcal disconnect`. This revokes the
  Google permission and deletes the stored key, the link and the cached events.
- You can also revoke access at any time at <https://myaccount.google.com/permissions>.
- Uninstalling GlassTech does all of the above automatically.

## Contact

Questions or concerns: open an issue at <https://github.com/natibs/glasstech-hud/issues>.
