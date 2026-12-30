# Donator skin usage

Run `cosmetic_stats.sql` on a test copy of `s14_dashboard`. The extDB3 account
needs SELECT, INSERT and UPDATE on `s14_dashboard.cosmetic_stats`, plus its
existing read access. Deploy the updated mission and `@extDB3/sql_custom/ina.ini`
together, then restart the test server.

Use two Donators who own premade skin A. The first player should also own
skin B. Check the starting counts and allow time for asynchronous writes.

```sql
SELECT listing_id, apply_count, first_applied_at, last_applied_at
FROM s14_dashboard.cosmetic_stats
WHERE stat_date = UTC_DATE()
ORDER BY listing_id;
```

| Action in Donator → Skins | Expected change |
| --- | --- |
| Player 1 applies A with multiple texture slots | A gains 1 |
| Within 30 seconds, player 1 resets, reopens the menu, applies B, then applies A again | B gains 1. A still applies but its count stays unchanged |
| Within the same window, player 2 applies A | A gains 1 |
| Player 1 applies A just over 30 seconds after the first use | A gains 1 even if the previous attempt was more recent |
| Leave the menu open for over five minutes, then apply a still-owned skin | The skin gains 1 |
| Select without applying, reset, or try a missing or incompatible skin | No change |
| Apply a custom commission or use the separate PMC Skins menu | No change |

To check the server cooldown independently, repeat the first application and
immediately send `[player, lbValue [1804, lbCurSel 1804]] remoteExecCall ['QS_fnc_serverRecordCosmeticUsage',2]`
from the test client with the same row selected. Only the original application
should count. Sending an unowned ID should leave all counts unchanged.
