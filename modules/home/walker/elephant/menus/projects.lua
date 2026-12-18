Name = "projects"
NamePretty = "Projects"
Description = "Open a project in your editor"

-- ~/Projects follows the ghq layout: <host>/<owner>/<repo>, with GitLab
-- subgroups adding levels (gitlab.com/<group>/<subgroup>/<repo>) and
-- folders without a git remote under local/<name>.
--
-- A project is any folder holding a .git (folder or file) below a top-level
-- folder, plus every folder directly in local/. The top-level folders
-- themselves are not listed, and dot-folders (.worktrees, .claude, ...) and
-- node_modules are never searched. The search stops at a repo, so it never
-- walks into a repo's own files.
local max_depth = 6

local function shell_quote(s)
    return "'" .. s:gsub("'", "'\\''") .. "'"
end

function GetEntries()
    local entries = {}
    local projects_dir = os.getenv("HOME") .. "/Projects"
    local q = shell_quote(projects_dir)

    local cmd = "cd " .. q .. " && { "
        .. "find . -mindepth 1 -maxdepth " .. max_depth
        .. " \\( -name '.*' -o -name node_modules \\) -prune"
        .. " -o -type d -exec test -e '{}/.git' \\; -print -prune; "
        .. "find ./local -mindepth 1 -maxdepth 1 -type d ! -name '.*'; "
        .. "} 2>/dev/null | sed 's|^\\./||' | sort -u -V"

    local handle = io.popen(cmd)

    if handle then
        for rel in handle:lines() do
            local name = rel:match("([^/]+)$")
            -- Skip anything sitting directly in ~/Projects: only search inside
            -- the top-level folders.
            if name and rel:find("/", 1, true) then
                local path = projects_dir .. "/" .. rel
                table.insert(entries, {
                    Text = name,
                    Subtext = rel,
                    Value = path,
                    Actions = {
                        -- Default action: Open in VSCode
                        activate = "code " .. shell_quote(path),
                    }
                })
            end
        end
        handle:close()
    end

    return entries
end
