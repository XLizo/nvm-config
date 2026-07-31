local keymap = vim.keymap.set

-- 窗口移动
keymap("n", "<C-h>", "<C-w>h", { desc = "移动到左侧窗口" })
keymap("n", "<C-j>", "<C-w>j", { desc = "移动到下方窗口" })
keymap("n", "<C-k>", "<C-w>k", { desc = "移动到上方窗口" })
keymap("n", "<C-l>", "<C-w>l", { desc = "移动到右侧窗口" })

-- 分屏
keymap("n", "<leader>sv", "<cmd>vsplit<cr>", { desc = "左右分屏" })
keymap("n", "<leader>sh", "<cmd>split<cr>", { desc = "上下分屏" })
keymap("n", "<leader>sq", "<cmd>close<cr>", { desc = "关闭当前窗口" })
keymap("n", "<leader>so", "<cmd>only<cr>", { desc = "只保留当前窗口" })

-- 已打开文件切换
keymap("n", "<S-l>", "<cmd>bnext<cr>", { desc = "下一个文件" })
keymap("n", "<S-h>", "<cmd>bprevious<cr>", { desc = "上一个文件" })
keymap("n", "<leader>bd", "<cmd>bdelete<cr>", { desc = "关闭当前文件" })
keymap("n", "<leader>cd", vim.diagnostic.open_float, { desc = "Show line diagnostics" })
keymap("n", "[d", function()
  vim.diagnostic.jump({ count = -1, float = true })
end, { desc = "Previous diagnostic" })
keymap("n", "]d", function()
  vim.diagnostic.jump({ count = 1, float = true })
end, { desc = "Next diagnostic" })

vim.api.nvim_create_user_command("LspInfo", function()
  local clients = vim.lsp.get_clients({ bufnr = 0 })
  local diagnostics = vim.diagnostic.get(0)
  local lines = {
    ("Buffer: %s"):format(vim.api.nvim_buf_get_name(0)),
    ("Diagnostics: %d"):format(#diagnostics),
  }

  if #clients == 0 then
    table.insert(lines, "No LSP clients attached.")
  else
    table.insert(lines, "Attached LSP clients:")

    for _, client in ipairs(clients) do
      table.insert(lines, ("- %s"):format(client.name))
      table.insert(lines, ("  root: %s"):format(client.root_dir or ""))
      table.insert(lines, ("  cmd: %s"):format(table.concat(client.config.cmd or {}, " ")))
    end
  end

  vim.notify(table.concat(lines, "\n"), vim.log.levels.INFO, { title = "LspInfo" })
end, { desc = "Show LSP clients attached to the current buffer" })

vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(event)
    local opts = { buffer = event.buf }
    local client = event.data and vim.lsp.get_client_by_id(event.data.client_id)

    keymap("n", "gd", vim.lsp.buf.definition, vim.tbl_extend("force", opts, { desc = "Go to definition" }))
    keymap("n", "gD", vim.lsp.buf.declaration, vim.tbl_extend("force", opts, { desc = "Go to declaration" }))
    keymap("n", "gr", vim.lsp.buf.references, vim.tbl_extend("force", opts, { desc = "Go to references" }))
    keymap("n", "K", vim.lsp.buf.hover, vim.tbl_extend("force", opts, { desc = "Hover docs" }))
    keymap("n", "<leader>rn", vim.lsp.buf.rename, vim.tbl_extend("force", opts, { desc = "Rename symbol" }))
    keymap({ "n", "v" }, "<leader>ca", vim.lsp.buf.code_action, vim.tbl_extend("force", opts, { desc = "Code action" }))
    keymap("n", "<leader>cf", function()
      vim.lsp.buf.format({ async = true })
    end, vim.tbl_extend("force", opts, { desc = "Format file" }))

    if client and client:supports_method("textDocument/inlayHint", event.buf) then
      keymap("n", "<leader>th", function()
        local enabled = vim.lsp.inlay_hint.is_enabled({ bufnr = event.buf })
        vim.lsp.inlay_hint.enable(not enabled, { bufnr = event.buf })
      end, vim.tbl_extend("force", opts, { desc = "Toggle inlay hints" }))
    end
  end,
})
