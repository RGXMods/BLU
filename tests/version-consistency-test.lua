-- The canonical TOC owns the consolidation version; every shipped TOC and the
-- core fallback must agree.
local function read(path)
    local file = assert(io.open(path, "rb"))
    local value = file:read("*a")
    file:close()
    return value
end

local tocPaths = {
    "BLU.toc", "BLU_Forever.toc", "BLU_Vanilla.toc", "BLU_TBC.toc", "BLU_Mists.toc",
}
local toc = read("BLU.toc")
local version = assert(toc:match("## Version:%s*(%S+)"))
assert(version == "v9.1.11", "the release candidate uses the approved v9.1.11 line")
for _, path in ipairs(tocPaths) do
    local text = read(path)
    assert(text:match("## Version:%s*(%S+)") == version, path .. " agrees with the canonical version")
end
assert(toc:match("## Interface:%s*(%S+)") == "120107", "the Retail TOC targets 12.1.7")
assert(read("BLU_Forever.toc"):match("## Interface:%s*(%S+)") == "16001",
    "the Forever TOC targets 1.60.1")
assert(read("BLU_Vanilla.toc"):match("## Interface:%s*(%S+)") == "11509",
    "the Classic Era TOC targets 1.15.9")
assert(read("BLU_TBC.toc"):match("## Interface:%s*(%S+)") == "20506",
    "the Anniversary TOC targets 2.5.6")
assert(read("BLU_Mists.toc"):match("## Interface:%s*(%S+)") == "50504",
    "the Mists TOC targets 5.5.4")

local core = read("core/core.lua")
assert(core:find('version = "' .. version .. '"', 1, true),
    "the core fallback agrees with the TOC")
local flavors = read("tools/consolidation/flavors.json")
assert(flavors:find('"versionSource": "BLU.toc"', 1, true),
    "the flavor contract takes its version from the canonical TOC")
assert(not flavors:find("stage-forever", 1, true)
    and not flavors:find("stage-flavor", 1, true),
    "the retired staging paths are not referenced by the flavor contract")
assert(not flavors:find("(Forever)", 1, true) and not flavors:find("(Classic)", 1, true),
    "all client TOCs use the canonical BLU title without a flavor suffix")
assert(flavors:find('"legacyProfileSuffix": "Forever"', 1, true)
    and flavors:find('"legacyProfileSuffix": "Classic"', 1, true),
    "each legacy source owns its picker suffix")
local options = read("core/interface/options/main.lua")
assert(not options:find("flavorSuffix", 1, true)
    and not options:find("WoW Forever", 1, true)
    and not options:find("WoW Classic", 1, true),
    "the shared options header presents one client-neutral BLU identity")
local changes = read("docs/CHANGES.md")
assert(changes:sub(1, #("# " .. version)) == "# " .. version,
    "the current changelog identifies the same version")
local optionsMain = read("core/interface/options/main.lua")
assert(optionsMain:find('CURRENT_CHANGELOG_VERSION = "' .. version .. '"', 1, true),
    "the in-game changelog identifies the same version as the TOC")
-- The current release line must not carry a candidate or unreleased marker, and
-- the user-facing notes must exist for the release step.
local firstSection = changes:match("^#" .. "([^#]*)")
assert(firstSection and not firstSection:lower():find("unreleased", 1, true)
    and not firstSection:lower():find("candidate", 1, true),
    "a released version is not described as an unreleased candidate")
local notes = io.open("docs/changelogs/" .. version:sub(2) .. ".md", "rb")
assert(notes, "the release has user-facing notes at docs/changelogs/<version>.md")
notes:close()
print("VERSION CONSISTENCY OK (" .. version .. " shipped by five TOCs, fallback and flavor contract)")
