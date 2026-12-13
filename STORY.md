# Case File 1: Chart Server

A near-miss during a routine crossing — an engine-control anomaly
nobody on the bridge could explain — turned a minor incident report
into a full review of Fathomline Shipping's network. What the review
found was worse than one bad sensor: the fleet's shoreside IT network
and its ships' own operational-technology network had never been
properly segmented, and neither had been audited in years.

**Teodor Ibarra**, the independent OT/ICS consultant brought in to
find out how far that reaches, starts at the most obvious thing still
sitting on the open network: the chart and manual distribution server
every vessel in the fleet pulls updates from.

It takes anonymous FTP. The public charts directory lists exactly what
it's supposed to — until its own vessel roster casually mentions a
second share, never listed, never announced, just reachable if you
already know its name. That share holds a migration backup nobody
ever deleted, with a maintenance account's password still good.

That password opens a restricted share, then a shell over SSH, then —
because nobody ever scoped the sudo rule any tighter than "can run
`find`" — the whole chart server. One box down. Whatever's wrong with
Fathomline's network, this was the easy part.
