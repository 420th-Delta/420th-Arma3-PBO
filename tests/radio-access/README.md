# Radio access regression checks

Run `node tests/radio-access/validate_source.cjs` from the repository root.
The script checks the SQF source. Verify actual voice transmission with two
clients on a test server, with radios equipped and a listener on the same side.

1. Join with an account in the `ALL` whitelist. Speak out loud using both
   Push To Talk and Voice Over Net on Side, then try the dedicated Side key.
   Confirm the listener hears each transmission and the speaker stays on Side.
2. Repeat on Global as a logged-in server admin in `ALL`. The mission disables
   Global by default, so whitelist membership alone is insufficient.
3. Delay the whitelist response until after clientCore starts, or grant `ALL`
   during play. After the update, repeat both tests without respawning.
4. Respawn and repeat. If Commander is enabled, switch out of that role and
   verify staff still have Side voice.
5. Revoke `ALL` during play. Confirm an ordinary rifleman can still type on
   Side but cannot transmit there or on Global. Check that removing the radio
   also prevents a staff member from transmitting on Side.
