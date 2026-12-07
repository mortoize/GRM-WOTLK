# Online profession link

Use Roster -> right-click an online character -> Request profession link, or /grm profession. Enter an actually online guild character and a profession name or numeric skill ID, then Request link. Only that character can answer for itself. If the client cannot produce its native link, ask it to open the profession.

The reply is targeted addon WHISPER, limited in size and rate, and accepted only for the matching active request. Open profession displays the native trade link. The link exists only in memory, expires after 60 seconds and is cleared on window close, target/profession change, guild change or disconnect. It is not written to DataStore, InspectData, GRM SavedVariables, export, audit or chat. A request expires after 12 seconds.
