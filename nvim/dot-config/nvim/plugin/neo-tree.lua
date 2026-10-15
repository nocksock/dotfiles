require "baggage".from "https://github.com/nvim-tree/nvim-tree.lua"

local function my_on_attach(bufnr)
    local api = require("nvim-tree.api")

    local function opts(desc)
      return { desc = "nvim-tree: " .. desc, buffer = bufnr, noremap = true, silent = true, nowait = true }
    end

    -- OR use all default mappings
    api.map.on_attach.default(bufnr)

    -- remove a default
    vim.keymap.del("n", "-", { buffer = bufnr })
  end

require("nvim-tree").setup({
    sort = {
        sorter = "case_sensitive",
    },
    view = {
        width = 30,
    },
    renderer = {
        group_empty = true,
    },
    on_attach = my_on_attach,
    hijack_directories = {
        enable = false,
        auto_open = false,
    },
})
