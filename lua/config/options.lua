vim.g.mapleader = " "
vim.g.maplocalleader = " "

local opt = vim.opt

opt.number = true
opt.relativenumber = true
opt.mouse = "a"
opt.clipboard = "unnamedplus"
opt.termguicolors = true
opt.signcolumn = "yes"
opt.splitright = true
opt.splitbelow = true
opt.ignorecase = true
opt.smartcase = true
opt.expandtab = true
opt.shiftwidth = 2
opt.tabstop = 2
opt.updatetime = 250
opt.timeoutlen = 400
opt.undofile = true

-- 让 nvim . 打开项目时更像编辑器：文件树在左，编辑区在右。
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1
