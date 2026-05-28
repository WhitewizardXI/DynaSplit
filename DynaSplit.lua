_addon.name = 'DynaSplit'
_addon.author = 'ChatGPT'
_addon.version = '1.8'
_addon.commands = {'ds', 'dynasplit'}

local texts = require('texts')

local tracking = false
local split_count = 1

local currency_totals = {
    ['one byne bill'] = 0,
    ['ordelle bronzepiece'] = 0,
    ['tukuku whiteshell'] = 0,
    ['one hundred byne bill'] = 0,
    ['montiont silverpiece'] = 0,
    ['lungo-nango jadeshell'] = 0,
}

local player_totals = {}

local hud = texts.new('${text}', {
    pos = {
        x = 100,
        y = 100
    },
    text = {
        font = 'Consolas',
        size = 10,
        alpha = 255,
    },
    flags = {
        right = false,
        bottom = false,
        bold = true,
    }
})

hud:show()

local function reset_totals()
    for k,_ in pairs(currency_totals) do
        currency_totals[k] = 0
    end

    player_totals = {}
end

local function get_byne_total()
    return currency_totals['one byne bill']
        + (currency_totals['one hundred byne bill'] * 100)
end

local function get_bronze_total()
    return currency_totals['ordelle bronzepiece']
        + (currency_totals['montiont silverpiece'] * 100)
end

local function get_shell_total()
    return currency_totals['tukuku whiteshell']
        + (currency_totals['lungo-nango jadeshell'] * 100)
end

local function build_split_text()
    local output = ''

    local byne_total = get_byne_total()
    local bronze_total = get_bronze_total()
    local shell_total = get_shell_total()

    output = output .. '[DynaSplit]\n\n'

    output = output .. string.format(
        'Tracking: %s\n',
        tracking and 'ON' or 'OFF'
    )

    output = output .. string.format(
        'Split Count: %d\n',
        split_count
    )

    output = output .. '\nRaw Totals:\n'

    for currency, amount in pairs(currency_totals) do
        output = output .. string.format(
            '%s x%d\n',
            currency,
            amount
        )
    end

    output = output .. '\nPer Person:\n'

    local byne_each = math.floor(byne_total / split_count)
    local byne_left = byne_total % split_count

    local bronze_each = math.floor(bronze_total / split_count)
    local bronze_left = bronze_total % split_count

    local shell_each = math.floor(shell_total / split_count)
    local shell_left = shell_total % split_count

    output = output .. string.format(
        'Byne Currency: %d each (%d leftover)\n',
        byne_each,
        byne_left
    )

    output = output .. string.format(
        'Bronze Currency: %d each (%d leftover)\n',
        bronze_each,
        bronze_left
    )

    output = output .. string.format(
        'Shell Currency: %d each (%d leftover)\n',
        shell_each,
        shell_left
    )

    return output
end

local function update_hud()
    hud:text(build_split_text())
end

local function export_log()
    local path = windower.addon_path .. 'logs/'

    windower.dir.create(path)

    local timestamp = os.date('%Y-%m-%d_%H-%M-%S')

    local file = io.open(
        path .. timestamp .. '.txt',
        'w'
    )

    if file then
        file:write(build_split_text())
        file:close()

        windower.add_to_chat(
            207,
            '[DynaSplit] Exported log: ' .. timestamp .. '.txt'
        )
    end
end

local function send_party_split()
    local byne_total = get_byne_total()
    local bronze_total = get_bronze_total()
    local shell_total = get_shell_total()

    local byne_each = math.floor(byne_total / split_count)
    local byne_left = byne_total % split_count

    local bronze_each = math.floor(bronze_total / split_count)
    local bronze_left = bronze_total % split_count

    local shell_each = math.floor(shell_total / split_count)
    local shell_left = shell_total % split_count

    windower.send_command(
        string.format('input /p Byne: %d each (%d leftover)', byne_each, byne_left)
    )

    windower.send_command(
        string.format('wait 1; input /p Bronze: %d each (%d leftover)', bronze_each, bronze_left)
    )

    windower.send_command(
        string.format('wait 2; input /p Shell: %d each (%d leftover)', shell_each, shell_left)
    )
end

local function send_player_totals(players)
    local totals = {
        byne_single = 0,
        byne_hundred = 0,
        bronze_single = 0,
        bronze_hundred = 0,
        shell_single = 0,
        shell_hundred = 0,
    }

    local valid_players = {}

    for _, player in ipairs(players) do
        player = player:lower()

        if player_totals[player] then
            table.insert(valid_players, player)

            totals.byne_single =
                totals.byne_single
                + (player_totals[player]['one byne bill'] or 0)

            totals.byne_hundred =
                totals.byne_hundred
                + (player_totals[player]['one hundred byne bill'] or 0)

            totals.bronze_single =
                totals.bronze_single
                + (player_totals[player]['ordelle bronzepiece'] or 0)

            totals.bronze_hundred =
                totals.bronze_hundred
                + (player_totals[player]['montiont silverpiece'] or 0)

            totals.shell_single =
                totals.shell_single
                + (player_totals[player]['tukuku whiteshell'] or 0)

            totals.shell_hundred =
                totals.shell_hundred
                + (player_totals[player]['lungo-nango jadeshell'] or 0)
        end
    end

    if #valid_players == 0 then
        windower.add_to_chat(
            207,
            '[DynaSplit] No matching player totals found.'
        )
        return
    end

    local label = table.concat(valid_players, '+')

    windower.send_command(
        string.format(
            'input /p %s -> Byne[%d/%d] Bronze[%d/%d] Shell[%d/%d]',
            label,
            totals.byne_single,
            totals.byne_hundred,
            totals.bronze_single,
            totals.bronze_hundred,
            totals.shell_single,
            totals.shell_hundred
        )
    )
end

-- =========================
-- EVENT: Incoming text
-- =========================
windower.register_event('incoming text', function(original)
    if not tracking then
        return
    end

    local item = original:lower():match('you find an? (.+) on the')
        or original:lower():match('obtains an? (.+)%.')

    if item then
        if currency_totals[item] ~= nil then
            currency_totals[item] = currency_totals[item] + 1

            windower.add_to_chat(
                207,
                string.format(
                    '[DynaSplit] %s +1 (%d)',
                    item,
                    currency_totals[item]
                )
            )

            update_hud()
        end
    end

    local treasurer, obtained_item = original:match(
        '([%a%d]+) obtains an? (.+)%.'
    )

    if treasurer and obtained_item then
        treasurer = treasurer:lower()
        obtained_item = obtained_item:lower()

        if player_totals[treasurer] == nil then
            player_totals[treasurer] = {
                ['one byne bill'] = 0,
                ['ordelle bronzepiece'] = 0,
                ['tukuku whiteshell'] = 0,
                ['one hundred byne bill'] = 0,
                ['montiont silverpiece'] = 0,
                ['lungo-nango jadeshell'] = 0,
            }
        end

        if player_totals[treasurer][obtained_item] ~= nil then
            player_totals[treasurer][obtained_item] =
                player_totals[treasurer][obtained_item] + 1
        end
    end
end)

-- =========================
-- EVENT: Commands
-- =========================
windower.register_event('addon command', function(command, ...)
    command = command and command:lower() or ''
    local args = {...}

    if command == 'start' then
        tracking = true

        if tonumber(args[1]) then
            split_count = tonumber(args[1])
        end

        windower.add_to_chat(
            207,
            string.format(
                '[DynaSplit] Tracking started. Split count: %d',
                split_count
            )
        )

        update_hud()

    elseif command == 'stop' then
        tracking = false

        windower.add_to_chat(
            207,
            '[DynaSplit] Tracking stopped.'
        )

        -- AUTO EXPORT ON STOP
        export_log()

    elseif command == 'reset' then
        reset_totals()
        update_hud()

        windower.add_to_chat(
            207,
            '[DynaSplit] Totals reset.'
        )

    elseif command == 'show' then
        update_hud()
        windower.add_to_chat(207, build_split_text())

    elseif command == 'split' then
        if tonumber(args[1]) then
            split_count = tonumber(args[1])

            windower.add_to_chat(
                207,
                string.format(
                    '[DynaSplit] Split count set to %d',
                    split_count
                )
            )

            update_hud()
        end

    elseif command == 'party' then
        send_party_split()

    elseif command == 'player' then
        if #args > 0 then
            send_player_totals(args)
        else
            windower.add_to_chat(
                207,
                '[DynaSplit] Usage: //ds player <name1> [name2] [name3]'
            )
        end

    elseif command == 'export' then
        export_log()

    elseif command == 'hide' then
        hud:hide()

    elseif command == 'hud' then
        hud:show()

    else
        windower.add_to_chat(207, '[DynaSplit] Commands:')
        windower.add_to_chat(207, '//ds start [players]')
        windower.add_to_chat(207, '//ds stop')
        windower.add_to_chat(207, '//ds reset')
        windower.add_to_chat(207, '//ds split [players]')
        windower.add_to_chat(207, '//ds show')
        windower.add_to_chat(207, '//ds party')
        windower.add_to_chat(207, '//ds player <name1> [name2] [name3]')
        windower.add_to_chat(207, '//ds export')
        windower.add_to_chat(207, '//ds hide')
        windower.add_to_chat(207, '//ds hud')
    end
end)

-- =========================
-- EVENT: Logout auto-export
-- =========================
windower.register_event('logout', function()
    if tracking then
        export_log()
    end
end)

-- =========================
-- OPTIONAL SAFETY FIX
-- =========================
windower.register_event('load', function()
    tracking = false
end)

update_hud()