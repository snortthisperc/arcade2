-- Load all arcade games
if file.Exists("arcade/client/games/cl_snake.lua", "LUA") then
    include("arcade/client/games/cl_snake.lua")
    print("[ARCADE] Snake game loaded!")
else
    print("[ARCADE] Snake game file missing!")
end