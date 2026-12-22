vim.filetype.add({ filename = { [".aliases"] = "sh" } })

-- In a chezmoi source, dot_zshrc is .zshrc and config.toml.tmpl is toml, with the template's highlighting on top. The
-- source folder comes from chezmoi source-path
vim.g["chezmoi#use_external"] = 1
vim.g["chezmoi#use_tmp_buffer"] = 1
vim.pack.add({ "https://github.com/alker0/chezmoi.vim" })
