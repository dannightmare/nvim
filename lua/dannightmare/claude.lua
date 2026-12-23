-- Toggleable Claude Code CLI terminal
-- :Claude [args]     toggle the Claude split (args are passed to `claude` on first start)
-- :ClaudeSend        (visual) send selected lines to Claude
-- <leader>cc         toggle (normal + terminal mode via <C-q>)

local M = {}

local state = { buf = nil, win = nil, job = nil }

local function buf_valid()
    return state.buf and vim.api.nvim_buf_is_valid(state.buf)
end

local function win_valid()
    return state.win and vim.api.nvim_win_is_valid(state.win)
end

local function open_win()
    vim.cmd("botright vsplit")
    vim.cmd("vertical resize " .. math.floor(vim.o.columns * 0.4))
    state.win = vim.api.nvim_get_current_win()
    vim.wo[state.win].number = false
    vim.wo[state.win].relativenumber = false
    vim.wo[state.win].signcolumn = "no"
    vim.wo[state.win].winfixwidth = true
end

function M.open(args)
    if win_valid() then
        vim.api.nvim_set_current_win(state.win)
        vim.cmd("startinsert")
        return
    end

    open_win()

    if buf_valid() then
        vim.api.nvim_win_set_buf(state.win, state.buf)
    else
        state.buf = vim.api.nvim_create_buf(false, true)
        vim.api.nvim_win_set_buf(state.win, state.buf)
        local cmd = { "claude" }
        vim.list_extend(cmd, args or {})
        state.job = vim.fn.jobstart(cmd, {
            term = true,
            cwd = vim.fn.getcwd(),
            on_exit = function()
                vim.schedule(function()
                    if win_valid() and #vim.api.nvim_list_wins() > 1 then
                        vim.api.nvim_win_close(state.win, true)
                    end
                    if buf_valid() then
                        vim.api.nvim_buf_delete(state.buf, { force = true })
                    end
                    state = { buf = nil, win = nil, job = nil }
                end)
            end,
        })
        vim.bo[state.buf].bufhidden = "hide"
        vim.bo[state.buf].buflisted = false
        vim.keymap.set("t", "<C-q>", M.toggle, { buffer = state.buf, desc = "Hide Claude" })
    end

    vim.cmd("startinsert")
end

function M.hide()
    if win_valid() then
        vim.api.nvim_win_hide(state.win)
    end
    state.win = nil
end

function M.toggle(args)
    if win_valid() then
        M.hide()
    else
        M.open(args)
    end
end

function M.send(text)
    if not state.job then
        M.open()
    end
    -- bracketed paste so newlines don't submit the prompt
    vim.fn.chansend(state.job, "\27[200~" .. text .. "\27[201~")
    M.open()
end

vim.api.nvim_create_user_command("Claude", function(opts)
    M.toggle(opts.fargs)
end, { nargs = "*", desc = "Toggle Claude Code terminal" })

vim.api.nvim_create_user_command("ClaudeSend", function(opts)
    local lines = vim.api.nvim_buf_get_lines(0, opts.line1 - 1, opts.line2, false)
    local file = vim.fn.expand("%:.")
    local header = string.format("%s:%d-%d\n", file, opts.line1, opts.line2)
    M.send(header .. "```\n" .. table.concat(lines, "\n") .. "\n```\n")
end, { range = true, desc = "Send selection to Claude" })

vim.keymap.set("n", "<leader>cc", M.toggle, { desc = "Toggle Claude" })
vim.keymap.set("v", "<leader>cc", ":ClaudeSend<CR>", { desc = "Send selection to Claude", silent = true })

return M
