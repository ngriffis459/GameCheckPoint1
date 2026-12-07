--!strict
-- Engine-level tunables shared by every game built on this base.
-- NOTE: replicated to clients. Nothing secret here, and the server never
-- trusts a client-reported value from this file.

return table.freeze({
	PROFILE_VERSION = 1,
	AUTOSAVE_INTERVAL = 60,
	REMOTES_FOLDER = "Remotes",
})
