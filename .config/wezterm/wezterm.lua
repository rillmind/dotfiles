-- ~/.config/wezterm/wezterm.lua
-- Terminal do Windows. Simples e leve, no espírito do Ghostty: mux só sob demanda,
-- sem barra de status; só a barra de abas, sempre visível.

local wezterm = require 'wezterm'
local act = wezterm.action
local config = wezterm.config_builder()

-- --- Shell e aparência ---

config.default_prog = { 'pwsh.exe', '-NoLogo' }
config.check_for_updates = false

config.color_scheme = 'Catppuccin Mocha'
-- Tmux Cantos: as bordas arredondadas dos quadrados da barra de abas (a mesma do tmux)
config.font_dirs = { wezterm.home_dir .. '/dotfiles/.config/tmux/fonte' }
config.font = wezterm.font_with_fallback { 'JetBrainsMono Nerd Font', 'Tmux Cantos' }
config.font_size = 16

config.window_decorations = 'RESIZE'
config.window_padding = { left = 4, right = 4, top = 2, bottom = 0 }
config.window_close_confirmation = 'NeverPrompt'

config.default_cursor_style = 'SteadyBlock'
config.cursor_blink_rate = 0
config.hide_mouse_cursor_when_typing = true
config.audible_bell = 'Disabled'
config.scrollback_lines = 10000

-- --- Desempenho / fluidez ---

-- DirectX 12 via WebGPU, na GPU integrada (não acorda a NVIDIA só pra abrir o terminal)
config.front_end = 'WebGpu'
config.webgpu_power_preference = 'LowPower'
config.max_fps = 120 -- a tela é 120 Hz
config.animation_fps = 1 -- sem transições suavizadas: tudo muda na hora

-- --- Barra de abas ---

config.use_fancy_tab_bar = false
config.hide_tab_bar_if_only_one_tab = false
config.show_new_tab_button_in_tab_bar = false
config.tab_max_width = 40

-- Mesmo visual da barra do tmux (visual.conf): número num quadrado arredondado
-- e título num fundo um pouco mais claro que a barra; cores do Catppuccin Mocha
local cor = {
  mantle = '#181825', base = '#1e1e2e', surface0 = '#313244', surface1 = '#45475a',
  overlay2 = '#9399b2', text = '#cdd6f4', mauve = '#cba6f7', yellow = '#f9e2af', green = '#a6e3a1',
}
-- bordas de meia célula da fonte Tmux Cantos: borda + 1 dígito + borda dá um quase quadrado
local ESQ, DIR = utf8.char(0xF8E0), utf8.char(0xF8E1)

config.colors = { tab_bar = { background = cor.mantle } }

-- Mostra só a pasta atual (o título que o oh-my-posh define é o caminho completo)
wezterm.on('format-tab-title', function(tab)
  local titulo = tab.tab_title ~= '' and tab.tab_title or tab.active_pane.title
  titulo = titulo:gsub('^%s+', ''):gsub('[/\\]+$', '')
  titulo = wezterm.truncate_right(titulo:match('([^/\\]+)$') or titulo, 30)

  -- ativa: número em mauve e título em surface0; as outras: surface1 e base
  -- (amarelo no número quando a aba teve saída nova, como o activity do tmux;
  -- exceto no Claude, que redesenha o spinner sem parar)
  local numero, fundo, letra = cor.surface1, cor.base, cor.overlay2
  local processo = (tab.active_pane.foreground_process_name or ''):lower()
  if tab.is_active then
    numero, fundo, letra = cor.mauve, cor.surface0, cor.text
  elseif tab.active_pane.has_unseen_output and not processo:find('claude') then
    numero = cor.yellow
  end
  local cor_num = tab.is_active and cor.mantle or cor.text

  return {
    { Background = { Color = cor.mantle } }, { Foreground = { Color = numero } }, { Text = ESQ },
    { Background = { Color = numero } }, { Foreground = { Color = cor_num } },
    { Attribute = { Intensity = tab.is_active and 'Bold' or 'Normal' } }, { Text = tostring(tab.tab_index + 1) },
    { Attribute = { Intensity = 'Normal' } },
    { Background = { Color = fundo } }, { Foreground = { Color = numero } }, { Text = DIR },
    { Foreground = { Color = letra } }, { Text = ' ' .. titulo },
    { Background = { Color = cor.mantle } }, { Foreground = { Color = fundo } }, { Text = DIR },
    { Text = ' ' },
  }
end)

-- --- Atalhos ---

-- Ctrl+C copia se houver seleção; senão manda o Ctrl+C normal (interromper)
local copiar_ou_interromper = wezterm.action_callback(function(window, pane)
  if window:get_selection_text_for_pane(pane) ~= '' then
    window:perform_action(act.CopyTo 'Clipboard', pane)
    window:perform_action(act.ClearSelection, pane)
  else
    window:perform_action(act.SendKey { key = 'c', mods = 'CTRL' }, pane)
  end
end)

config.keys = {
  -- Abas
  { key = 't', mods = 'CTRL', action = act.SpawnTab 'CurrentPaneDomain' },
  { key = 'q', mods = 'CTRL', action = act.CloseCurrentTab { confirm = false } },
  { key = 'h', mods = 'CTRL', action = act.ActivateTabRelative(-1) },
  { key = 'l', mods = 'CTRL', action = act.ActivateTabRelative(1) },
  { key = 'LeftArrow', mods = 'SHIFT', action = act.ActivateTabRelative(-1) },
  { key = 'RightArrow', mods = 'SHIFT', action = act.ActivateTabRelative(1) },
  { key = 'h', mods = 'CTRL|SHIFT', action = act.MoveTabRelative(-1) },
  { key = 'l', mods = 'CTRL|SHIFT', action = act.MoveTabRelative(1) },

  -- Painéis
  { key = 'h', mods = 'CTRL|ALT', action = act.ActivatePaneDirection 'Left' },
  { key = 'j', mods = 'CTRL|ALT', action = act.ActivatePaneDirection 'Down' },
  { key = 'k', mods = 'CTRL|ALT', action = act.ActivatePaneDirection 'Up' },
  { key = 'l', mods = 'CTRL|ALT', action = act.ActivatePaneDirection 'Right' },
  { key = 'u', mods = 'CTRL', action = act.SplitHorizontal { domain = 'CurrentPaneDomain' } },
  { key = 'i', mods = 'CTRL', action = act.SplitPane { direction = 'Down', size = { Percent = 30 } } },
  { key = 'z', mods = 'CTRL', action = act.TogglePaneZoomState },

  -- Área de transferência
  { key = 'c', mods = 'CTRL', action = copiar_ou_interromper },
  { key = 'v', mods = 'CTRL', action = act.PasteFrom 'Clipboard' },
  { key = 'v', mods = 'CTRL|SHIFT', action = act.PasteFrom 'Clipboard' },

  -- Shift+Enter: nova linha no Claude Code
  { key = 'Enter', mods = 'SHIFT', action = act.SendString '\x1b\r' },
}

-- --- Mux sob demanda (aliases t/tn/ta/td no perfil do pwsh) ---

-- O shell manda a user var "wezmux" (comando|carimbo) e a própria janela anexa
-- ou desanexa o domínio "unix": as abas do mux entram e saem desta janela.
wezterm.on('user-var-changed', function(window, pane, nome, valor)
  if nome ~= 'wezmux' then return end
  local comando = valor:match('^(%w+)')
  if comando == 'attach' then
    window:perform_action(act.AttachDomain 'unix', pane)
  elseif comando == 'detach' then
    window:perform_action(act.DetachDomain { DomainName = 'unix' }, pane)
  end
end)

-- Na direita da barra, como o status-right do tmux: bloco verde com o ícone de
-- terminal e o nome da sessão (o título da aba no mux) quando a aba ativa é do mux
wezterm.on('update-status', function(window, pane)
  if pane:get_domain_name() ~= 'unix' then
    window:set_right_status ''
    return
  end
  local sessao = pane:tab() and pane:tab():get_title() or ''
  window:set_right_status(wezterm.format {
    { Background = { Color = cor.mantle } }, { Foreground = { Color = cor.green } }, { Text = ESQ },
    { Background = { Color = cor.green } }, { Foreground = { Color = cor.mantle } },
    { Attribute = { Intensity = 'Bold' } }, { Text = wezterm.nerdfonts.fa_terminal .. '  ' .. (sessao ~= '' and sessao or 'mux') },
    { Background = { Color = cor.mantle } }, { Foreground = { Color = cor.green } }, { Text = DIR },
  })
end)

-- Ctrl+1..9 vão direto para a aba
for i = 1, 9 do
  table.insert(config.keys, { key = tostring(i), mods = 'CTRL', action = act.ActivateTab(i - 1) })
end

-- Botão direito cola
config.mouse_bindings = {
  { event = { Down = { streak = 1, button = 'Right' } }, mods = 'NONE', action = act.PasteFrom 'Clipboard' },
}

return config
