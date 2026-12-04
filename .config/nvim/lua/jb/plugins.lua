-- Plugins
return {
  -- Colorscheme
  {
    "folke/tokyonight.nvim",
    lazy = false,
    priority = 1000,
    config = function()
      require('tokyonight').setup({
        style = 'moon',
        dim_inactive = true,
        styles = {
          keywords = {
            italic = false,
          },
        },
      })
      vim.cmd [[colorscheme tokyonight]]
    end,
  },

  -- Setup
  'folke/lazy.nvim',
  'lewis6991/impatient.nvim',
  'nvim-lua/plenary.nvim',

  -- TreeSitter
  { import = 'jb.treesitter' },

  -- File explorer
  { import = 'jb.file-explorer' },

  -- LSP
  { import = 'jb.lsp' },

  -- Snippets
  {
    'L3MON4D3/LuaSnip',
    config = function()
      require('jb.snippets')
    end
  },

  -- Completion
  { import = 'jb.completion' },

  -- Fuzzy Finder
  { import = 'jb.fuzzy-finder' },

  -- Statusline
  {
    'nvim-lualine/lualine.nvim',
    dependencies = {
      'kyazdani42/nvim-web-devicons',
    },
    config = function()
      require('jb.statusline')
    end,
  },

  -- Git
  'tpope/vim-fugitive',

  -- Comments
  {
    'nvim-mini/mini.comment',
    version = false,
    opts = {
      mappings = {
        comment_line = '<leader>c<Space>',
        comment_visual = '<leader>c<Space>',
      },
    },
  },

  -- Formatting
  -- https://github.com/editorconfig/editorconfig-vim
  'editorconfig/editorconfig-vim',
  -- 'tpope/vim-sleuth',
  {
    'stevearc/conform.nvim',
    event = { 'BufWritePre' },
    cmd = { 'ConformInfo' },
    config = function()
      local slow_format_filetypes = {}

      require('conform').setup({
        formatters_by_ft = {
          css = { 'prettierd', 'prettier', stop_after_first = true },
          javascript = { 'oxfmt', 'prettierd', 'prettier', stop_after_first = true },
          javascriptreact = { 'oxfmt', 'prettierd', 'prettier', stop_after_first = true },
          typescript = { 'oxfmt', 'prettierd', 'prettier', stop_after_first = true },
          typescriptreact = { 'oxfmt', 'prettierd', 'prettier', stop_after_first = true },
          json = { 'prettierd', 'prettier', stop_after_first = true },
          markdown = { 'prettierd', 'prettier', stop_after_first = true },
          scss = { 'prettierd', 'prettier', stop_after_first = true },
          yaml = { 'prettierd', 'prettier', stop_after_first = true },
        },

        -- https://github.com/stevearc/conform.nvim/blob/master/doc/recipes.md#automatically-run-slow-formatters-async
        format_on_save = function(bufnr)
          if slow_format_filetypes[vim.bo[bufnr].filetype] then
            return
          end
          local function on_format(err)
            if err and err:match('timeout$') then
              slow_format_filetypes[vim.bo[bufnr].filetype] = true
            end
          end

          return { timeout_ms = 200, lsp_fallback = true }, on_format
        end,

        format_after_save = function(bufnr)
          if not slow_format_filetypes[vim.bo[bufnr].filetype] then
            return
          end
          return { lsp_fallback = true }
        end,
      })
    end,
  },

  {
    'folke/todo-comments.nvim',
    config = function()
      require('todo-comments').setup({
        -- show icons in the signs column
        signs = false,
        -- highlight = {
        --   before = '',
        --   keyword = 'fg',
        --   after = '',
        -- },
        -- keywords = {
        --   TODO = {
        --     color = 'todo',
        --   }
        -- },
        -- colors = {
        --   todo = { 'Todo' },
        -- },
      })
    end
  },

  -- Emmet
  'mattn/emmet-vim',

  -- JSX
  -- Note: this requires additional_vim_regex_highlighting = true in treesitter
  'maxmellon/vim-jsx-pretty',

  {
    'folke/snacks.nvim',
    priority = 1000,
    lazy = false,
    init = function()
      if vim.env.TERM_PROGRAM ~= 'rex' then
        return
      end
      vim.api.nvim_create_autocmd({ 'BufEnter', 'BufLeave', 'BufWinEnter', 'BufWinLeave' }, {
        group = vim.api.nvim_create_augroup('rex_snacks_image', { clear = true }),
        callback = function(event)
          if vim.bo[event.buf].filetype ~= 'image' then
            return
          end
          Snacks.image.placement.clean(event.buf)
          vim.schedule(function()
            if vim.api.nvim_buf_is_valid(event.buf) and #vim.fn.win_findbuf(event.buf) > 0 then
              Snacks.image.buf.attach(event.buf)
            end
          end)
        end,
      })
    end,
    ---@type snacks.Config
    opts = {
      bigfile = {
        enabled = true,
        notify = true,
      },
      gh = {
        enabled = false,
      },
      image = {
        enabled = true,
        force = vim.env.TERM_PROGRAM == 'rex',
      },
      indent = {
        enabled = false,
      },
      lazygit = {
        enabled = true,
      },
      notifier = {
        enabled = false,
      },
      picker = {
        enabled = false,
        sources = {
          gh_issue = {},
          gh_pr = {},
        },
        ui_select = true,
      },
      quickfile = {
        enabled = false,
      },
      statuscolumn = {
        enabled = false,
      },
      words = {
        enabled = false,
      },
      dashboard = {
        enabled = false,
      },
    },
    keys = {
      {
        "<leader>lg",
        function() Snacks.lazygit() end,
        desc = "LazyGit (snacks.nvim)",
      },
      { "<leader>gi", function() Snacks.picker.gh_issue() end,                  desc = "GitHub Issues (open)" },
      { "<leader>gI", function() Snacks.picker.gh_issue({ state = "all" }) end, desc = "GitHub Issues (all)" },
      { "<leader>gp", function() Snacks.picker.gh_pr() end,                     desc = "GitHub Pull Requests (open)" },
      { "<leader>gP", function() Snacks.picker.gh_pr({ state = "all" }) end,    desc = "GitHub Pull Requests (all)" },
    },
  },

  -- Startup screen
  {
    'goolord/alpha-nvim',
    config = function()
      local startify = require('alpha.themes.startify')
      require('alpha').setup(startify.config)
    end
  },

  -- Golang
  'fatih/vim-go',
}
