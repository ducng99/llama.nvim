# llama.nvim

Local LLM-assisted text completion for Neovim, powered by [llama.cpp](https://github.com/ggml-org/llama.cpp).

A rewrite of [llama.vim](https://github.com/ggml-org/llama.vim) with some from [copilot.lua](https://github.com/zbirenbaum/copilot.lua).

## Features

- **Fill-in-the-Middle (FIM)** — Inline suggestions as you type, triggered automatically or on demand.
- **Instruction-based editing** — Select code, describe what you want, and let the model rewrite it.
- **Fully local** — Runs through your own llama.cpp server. No data leaves your machine.

## Requirements

- [Neovim](https://neovim.io/) >= 0.13
- [llama.cpp](https://github.com/ggml-org/llama.cpp) server running with a FIM-capable model (e.g., CodeLlama, DeepSeek-Coder, Qwen2.5-Coder)
- `curl` executable available in your `$PATH` (used internally by Neovim's `vim.net.request`)

## Installation

### Using [lazy.nvim](https://github.com/folke/lazy.nvim)

```lua
{
  "ducng99/llama.nvim",
  config = function()
    require("llama").setup()
  end,
}
```

### Using [packer.nvim](https://github.com/wbthomason/packer.nvim)

```lua
use {
  "ducng99/llama.nvim",
  config = function()
    require("llama").setup()
  end,
}
```

## Quick Start

1. Start your llama.cpp server with a FIM model:

```bash
./llama-server \
  -m models/your-fim-model.gguf \
  --host 127.0.0.1 \
  --port 8012 \
  -c 4096
```

2. Open Neovim and start typing. FIM suggestions appear automatically (if enabled).

3. Accept a suggestion with `<Tab>` (default), or cycle through alternatives with `<M-]>` and `<M-[>`.

## Configuration

> For the latest defaults, check [`lua/llama/config.lua`](lua/llama/config.lua) — this README may be out of date.

```lua
require("llama").setup({
  -- Server endpoints
  endpoint_fim  = "http://127.0.0.1:8012/infill",
  endpoint_inst = "http://127.0.0.1:8012/v1/chat/completions",

  -- Model names (leave empty if not needed)
  model_fim  = "",
  model_inst = "",

  -- Extra body fields merged into the instruct request JSON
  -- e.g. { temperature = 0.1, top_p = 0.95 }
  inst_extra_body = {},

  -- Extra body fields merged into the FIM request JSON
  -- e.g. { temperature = 0.2, top_k = 20 }
  fim_extra_body = {},

  -- FIM configuration
  -- mode: "infill" (default) or "completion"
  -- format: "psm" | "pms" | "spm" (default: "psm") — token order in completion mode
  -- prefix/suffix/middle: FIM tokens (default to ChatML-style tokens)
  -- completion mode builds repo_name/file_sep headers from the current file
  -- and the filenames of the ring chunks, mirroring the server's /infill

  fim_config = {
    prefix    = '<|fim_prefix|>',
    suffix    = '<|fim_suffix|>',
    middle    = '<|fim_middle|>',
    repo_name = '<repo_name>',
    file_sep  = '<file_sep>',
    mode      = 'infill',
    format    = 'psm',
  },

  -- API key (leave empty if not needed)
  api_key = "",

  -- FIM settings
  n_prefix         = 256,   -- Context lines before cursor
  n_suffix         = 64,    -- Context lines after cursor
  n_predict        = 128,   -- Max tokens to generate
  stop_strings     = {},
  t_max_prompt_ms  = 500,   -- Max time waiting for first token
  t_max_predict_ms = 1000,  -- Max generation time
  show_info        = 2,     -- Info display level
  auto_fim         = true,  -- Enable auto-suggestions
  max_line_suffix  = 8,     -- Max lines for suffix context
  debounce         = 75,    -- Debounce delay (ms)

  -- Cache and ring buffer settings
  max_cache_keys  = 250,
  ring_n_chunks   = 16,
  ring_chunk_size = 64,
  ring_scope      = 1024,
  ring_update_ms  = 1000,

  -- Keymaps (all default to empty string, assign your own)
  keymaps = {
    fim_trigger     = "",
    fim_accept_full = "",
    fim_accept_line = "",
    fim_accept_word = "",
    inst_trigger    = "",
    inst_rerun      = "",
    inst_continue   = "",
    inst_accept     = "",
    inst_cancel     = "",
    debug_toggle    = "",
  },

  -- Highlight groups (fg/bg/cterm* accepted, see `:h nvim_set_hl`)
  theme = {
    llama_hl_fim_hint        = { fg = "#ff772f", ctermfg = 202 },
    llama_hl_fim_info        = { fg = "#77ff2f", ctermfg = 119 },
    llama_hl_inst_src        = { bg = "#554433", ctermbg = 236 },
    llama_hl_inst_virt_proc  = { fg = "#77ff2f", ctermfg = 119 },
    llama_hl_inst_virt_gen   = { fg = "#77ff2f", ctermfg = 119 },
    llama_hl_inst_virt_ready = { fg = "#ff772f", ctermfg = 202 },
  },

  -- Startup
  enable_at_startup = true,
})
```



## Commands

| Command | Description |
|---------|-------------|
| `:LlamaEnable` | Enable FIM auto-suggestions |
| `:LlamaDisable` | Disable FIM auto-suggestions |
| `:LlamaToggle` | Toggle FIM on/off |
| `:LlamaInstruct` | Open instruction-based editing prompt |
| `:LlamaDebug` | Toggle debug logging |

## Instruction-Based Editing

1. Visually select a block of code.
2. Run `:LlamaInstruct` (or your mapped key).
3. Type your instruction (e.g., "refactor to use list comprehension").
4. The model generates a diff or replacement.

## How It Works

llama.nvim communicates with a local llama.cpp HTTP server using:

- `/infill` endpoint for Fill-in-the-Middle predictions
- `/v1/chat/completions` for instruction-based editing

Context is built from open buffers, recently yanked text, and the current file. A ring buffer caches chunks for smarter prompts.

## Troubleshooting

**No suggestions appear?**

- Verify your llama.cpp server is running and accessible: `curl http://127.0.0.1:8012/health`
- Check that your model supports FIM (look for `<|fim_middle|>` or `<|fim_prefix|>` tokens).
- Enable debug mode (`:LlamaDebug`) and check `:messages` for request errors.

**Slow responses?**

- Reduce `n_predict` or `n_prefix` in config.
- Ensure your server has GPU acceleration enabled (`-ngl` flag).

## Acknowledgements

- [llama.vim](https://github.com/ggml-org/llama.cpp)
- [copilot.lua](https://github.com/zbirenbaum/copilot.lua)

## License

MIT
