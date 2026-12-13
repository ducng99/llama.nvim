local M = {}

local function build_headers(api_key)
  local headers = { ['Content-Type'] = 'application/json' }
  if api_key and api_key ~= '' then
    headers['Authorization'] = 'Bearer ' .. api_key
  end
  return headers
end

local function split_lines(str)
  local lines = {}
  local pos = 1
  while pos <= #str do
    local nl = str:find('\n', pos, true)
    if nl then
      table.insert(lines, str:sub(pos, nl - 1))
      pos = nl + 1
    else
      table.insert(lines, str:sub(pos))
      break
    end
  end
  if str:sub(-1) == '\n' then
    table.insert(lines, '')
  end
  return lines
end

function M.send_fim(request, on_response, on_exit)
  local cfg = require('llama.config').get()
  if cfg.model_fim and cfg.model_fim ~= '' then
    request.model = cfg.model_fim
  end
  local request_json = vim.fn.json_encode(request)

  local was_killed = false

  local job = vim.net.request('POST', cfg.endpoint_fim, {
    body = request_json,
    headers = build_headers(cfg.api_key),
  }, function(err, res)
    if on_response and not err and res and res.body and #res.body > 0 then
      on_response(nil, split_lines(res.body), nil)
    end
    if on_exit then
      on_exit(nil, err and 1 or 0, was_killed)
    end
  end)

  return {
    kill = function()
      was_killed = true
      pcall(function()
        job:close()
      end)
    end,
  }
end

function M.send_inst(request, on_response, on_exit)
  local cfg = require('llama.config').get()
  if cfg.model_inst and cfg.model_inst ~= '' then
    request.model = cfg.model_inst
  end
  for k, v in pairs(cfg.inst_extra_body) do
    request[k] = v
  end
  local request_json = vim.fn.json_encode(request)

  local was_killed = false

  local job = vim.net.request('POST', cfg.endpoint_inst, {
    body = request_json,
    headers = build_headers(cfg.api_key),
  }, function(err, res)
    if on_response and not err and res and res.body and #res.body > 0 then
      for _, line in ipairs(split_lines(res.body)) do
        on_response(nil, { line }, nil)
      end
    end
    if on_exit then
      on_exit(nil, err and 1 or 0, was_killed)
    end
  end)

  return {
    kill = function()
      was_killed = true
      pcall(function()
        job:close()
      end)
    end,
  }
end

function M.send_noop(request)
  local cfg = require('llama.config').get()
  if cfg.model_fim and cfg.model_fim ~= '' then
    request.model = cfg.model_fim
  end
  local request_json = vim.fn.json_encode(request)

  vim.net.request('POST', cfg.endpoint_fim, {
    body = request_json,
    headers = build_headers(cfg.api_key),
  }, nil)
end

function M.stop_job(job)
  if job then
    pcall(function()
      job:kill()
    end)
  end
end

return M
