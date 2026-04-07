gmcp.Event = gmcp.Event or {}
gmcp.Event.Combat = gmcp.Event.Combat or {}

gmcp.Event.Combat.End = { source="Humera" }
echo("\nStopping Combat...\n")
raiseEvent("gmcp.Event.Combat.End")