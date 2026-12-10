-- Funny Random Banners for Neovim Dashboard
local M = {}

local banners = {
  -- 1. Forgot the Dot Cat
  [[
       /\___/\
      (  o o  )   <-- you staring at an empty buffer
      (  =^=  )       because you forgot the "."
      (       )        after typing "nvim"
       (|   |)
      (_|   |_)
  ]],

  -- 2. Cursed Terminal Clippy
  [[
     .--.
    |  o |   ___________________________________
    | |  |  /                                   \
    | |  |  | Looks like you launched Neovim    |
    | || |  | with zero files!                  |
    | || |  |                                   |
    | `' |  | Want me to break your LSP         |
    `--'   \ and waste 3 hours on your config? /
            -----------------------------------
  ]],

  -- 3. Procrastination Duck
  [[
          __
       __( o)>  <-- QUACK
       \ <_. )      no folder detected.
        `---'       time to tweak init.lua for 4 hours
                    instead of doing actual work.
  ]],

  -- 4. The Classic Trap
  [[
                 .
                -|-
                 |
             .-'~~~`-.
           .'         `.
           |  R . I . P  |
           |             |
           | Opened nvim |
           |  by mistake |
           |   in 2019   |
           |             |
         ^^^^^^^^^^^^^^^^^^^
         still trying to type :wq
  ]],

  -- 5. No Folders Megamind
  [[
⠀⣞⢽⢪⢣⢣⢣⢫⡺⡵⣝⡮⣗⢷⢽⢽⢽⣮⡷⡽⣜⣜⢮⢺⣜⢷⢽⢝⡽⣝
⠸⡸⠜⠕⠕⠁⢁⢇⢏⢽⢺⣪⡳⡝⣎⣏⢯⢞⡿⣟⣷⣳⢯⡷⣽⢽⢯⣳⣫⠇
⠀⠀⢀⢀⢄⢬⢪⡪⡎⣆⡈⠚⠜⠕⠇⠗⠝⢕⢯⢫⣞⣯⣿ണ്ടി⡽⣏⢗⣗⠏⠀
⠀⠪⡪⡪⣪⢪⢺⢸⢢⢓⢆⢤⢀⠀⠀⠀⠀⠈⢊⢞⡾⣿⡯⣏⢮⠷⠁⠀⠀
⠀⠀⠀⠈⠊⠆⡃⠕⢕⢇⢇⢇⢇⢇⢏⢎⢎⢆⢄⠀⢑⣽⣿⢝⠲⠉⠀⠀⠀⠀
⠀⠀⠀⠀⠀⡿⠂⠠⠀⡇⢇⠕⢈⣀⠀⠁⠡⠣⡣⡫⣂⣿⠯⢪⠰⠂⠀⠀⠀⠀
⠀⠀⠀⠀⡦⡙⡂⢀⢤⢣⠣⡈⣾⡃⠠⠄⠀⡄⢱⣌⣶⢏⢊⠂⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⢝⡲⣜⡮⡏⢎⢌⢂⠙⠢⠐⢀⢘⢵⣽⣿⡿⠁⠁⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠨⣺⡺⡕⡕⡱⡑⡆⡕⡅⡕⡜⡼⢽⡻⠏⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⣼⣳⣫⣾⣵⣗⡵⡱⡡⢣⢑⢕⢜⢕⡝⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⣴⣿⣾⣿⣿⣿⡿⡽⡑⢌⠪⡢⡣⣣⡟⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⡟⡾⣿⢿⢿⢵⣽⣾⣼⣘⢸⢸⣞⡟⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠁⠇⠡⠩⡫⢿⣝⡻⡮⣒⢽⠋⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀
             NO PROJECT FOLDER?
  ]],

  -- 6. Startup Time Flex Snail
  [[
         .----.   @   @
        / .-"-.`.  \v/
        | | '\ \ \_/ )   0.04ms startup time achieved!
      ,-\ `-.' /.'  /    ...now what?
     '---`----'----'     you didn't even open a file bro.
  ]],

  -- 7. Bongo Cat
  [[
          /\_/\
         ( o.o )   *aggressive mechanical keyboard clacking*
         /(  ^  )\
    ____/  `---'  \____
   |  :q!  :q!  :wq!   |
   |___________________|
   bro there isn't even a file to save
  ]],

  -- 8. Existential Frog
  [[
          _     _
         (o)---(o)
        /         \    ribbit.
       /   \___/   \   42 plugins loaded.
      |             |  0 lines of code written today.
       \  .-----.  /   we are peaking.
        \_/     \_/
  ]],

  -- 9. Cave Possum
  [[
       ,     ,
      (\____/)
       (_oo_)     HISS!
         (O)      WHO TURNED ON THE TERMINAL?
       __||__    \)
     []/______\[] /   no directory found.
     / \______/ \/    go touch some grass
    /    /__\         or open a real project.
   (\   /____\
  ]],

  -- 10. Config Wizard
  [[
           _,-'|
        ,-'._  |
 .||,   |####\ |   YOU SHALL NOT CODE!
\.`',/  \####| |
= ,. =   |###| |   First you must fix that one
/ || \ ,-'\#/,'`.  deprecated plugin warning
  ||  ,'   `,,. `. that popped up 0.2s ago.
,|____,' , ,;' \| |
(3|\    _/|/'   _| |
 ||/,-''  | >-'' _,\
 ||'      ==\ ,-'  ,'
  ]],

  -- 11. Shift-Key Panic
  [[
      \  O  /
       \ | /     E492: Not an editor command: Wq
        \|/      E492: Not an editor command: WQ
        / \      E37: No write since last change
       /   \
    just pull the power cord out of the wall at this point
  ]],
}

math.randomseed(os.time())

function M.get_random_banner()
  local raw = banners[math.random(#banners)]
  local lines = vim.split(raw, "\n", { plain = true })
  -- trim empty leading & trailing lines
  while #lines > 0 and lines[1]:match("^%s*$") do
    table.remove(lines, 1)
  end
  while #lines > 0 and lines[#lines]:match("^%s*$") do
    table.remove(lines)
  end
  return lines
end

return M
