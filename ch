
local service = 5943;--Set your Platoboost Id 
local secret = "a03a8396-07ed-4d08-9b13-9d2deedc09d1"; --Set Your Platoboost Api key
local useNonce = true; 
local onMessage = function(message)  game:GetService("StarterGui"):SetCore("ChatMakeSystemMessage", { Text = message; }) end;


repeat task.wait(1) until game:IsLoaded() or game.Players.LocalPlayer;


local requestSending = false;
local fSetClipboard, fRequest, fStringChar, fToString, fStringSub, fOsTime, fMathRandom, fMathFloor, fGetHwid = setclipboard or toclipboard, request or http_request, string.char, tostring, string.sub, os.time, math.random, math.floor, gethwid or function() return game:GetService("Players").LocalPlayer.UserId end
local cachedLink, cachedTime = "", 0;
local HttpService = game:GetService("HttpService")

function lEncode(data)
    return HttpService:JSONEncode(data)
end
function lDecode(data)
    return HttpService:JSONDecode(data)
end
local function lDigest(input)
    local inputStr = tostring(input)
    
    
    local hash = {}
    for i = 1, #inputStr do
        table.insert(hash, string.byte(inputStr, i))
    end

    local hashHex = ""
    for _, byte in ipairs(hash) do
        hashHex = hashHex .. string.format("%02x", byte)
    end
    
    return hashHex
end
local host = "https://api.platoboost.com";
local hostResponse = fRequest({
    Url = host .. "/public/connectivity",
    Method = "GET"
});
if hostResponse.StatusCode ~= 200 or hostResponse.StatusCode ~= 429 then
    host = "https://api.platoboost.net";
end

function cacheLink()
    if cachedTime + (10*60) < fOsTime() then
        local response = fRequest({
            Url = host .. "/public/start",
            Method = "POST",
            Body = lEncode({
                service = service,
                identifier = lDigest(fGetHwid())
            }),
            Headers = {
                ["Content-Type"] = "application/json"
            }
        });

        if response.StatusCode == 200 then
            local decoded = lDecode(response.Body);

            if decoded.success == true then
                cachedLink = decoded.data.url;
                cachedTime = fOsTime();
                return true, cachedLink;
            else
                onMessage(decoded.message);
                return false, decoded.message;
            end
        elseif response.StatusCode == 429 then
            local msg = "you are being rate limited, please wait 20 seconds and try again.";
            onMessage(msg);
            return false, msg;
        end

        local msg = "Failed to cache link.";
        onMessage(msg);
        return false, msg;
    else
        return true, cachedLink;
    end
end



cacheLink();

local generateNonce = function()
    local str = ""
    for _ = 1, 16 do
        str = str .. fStringChar(fMathFloor(fMathRandom() * (122 - 97 + 1)) + 97)
    end
    return str
end


for _ = 1, 5 do
    local oNonce = generateNonce();
    task.wait(0.2)
    if generateNonce() == oNonce then
        local msg = "platoboost nonce error.";
        onMessage(msg);
        error(msg);
    end
end

local copyLink = function()
    local success, link = cacheLink();
    
    if success then
        print("SetClipBoard")
        fSetClipboard(link);
    end
end

local redeemKey = function(key)
    local nonce = generateNonce();
    local endpoint = host .. "/public/redeem/" .. fToString(service);

    local body = {
        identifier = lDigest(fGetHwid()),
        key = key
    }

    if useNonce then
        body.nonce = nonce;
    end

    local response = fRequest({
        Url = endpoint,
        Method = "POST",
        Body = lEncode(body),
        Headers = {
            ["Content-Type"] = "application/json"
        }
    });

    if response.StatusCode == 200 then
        local decoded = lDecode(response.Body);
        if decoded.success == true then
            if decoded.data.valid == true then
                if useNonce then
                    if decoded.data.hash == lDigest("true" .. "-" .. nonce .. "-" .. secret) then
                        return true;
                    else
                        onMessage("failed to verify integrity.");
                        return false;
                    end    
                else
                    return true;
                end
            else
                onMessage("key is invalid.");
                return false;
            end
        else
            if fStringSub(decoded.message, 1, 27) == "unique constraint violation" then
                onMessage("you already have an active key, please wait for it to expire before redeeming it.");
                return false;
            else
                onMessage(decoded.message);
                return false;
            end
        end
    elseif response.StatusCode == 429 then
        onMessage("you are being rate limited, please wait 20 seconds and try again.");
        return false;
    else
        onMessage("server returned an invalid status code, please try again later.");
        return false; 
    end
end


local verifyKey = function(key)
    if requestSending == true then
        onMessage("a request is already being sent, please slow down.");
        return false;
    else
        requestSending = true;
    end

    local nonce = generateNonce();
    local endpoint = host .. "/public/whitelist/" .. fToString(service) .. "?identifier=" .. lDigest(fGetHwid()) .. "&key=" .. key;

    if useNonce then
        endpoint = endpoint .. "&nonce=" .. nonce;
    end
    local response = fRequest({
        Url = endpoint,
        Method = "GET",
    });

    requestSending = false;

    if response.StatusCode == 200 then
        local decoded = lDecode(response.Body);
        if decoded.success == true then
            if decoded.data.valid == true then
                if useNonce then
                    return true;
                else
                    return true;
                end
            else
                if fStringSub(key, 1, 4) == "FREE_" then
                    return redeemKey(key);
                else
                    onMessage("key is invalid.");
                    return false;
                end
            end
        else
            onMessage(decoded.message);
            return false;
        end
    elseif response.StatusCode == 429 then
        onMessage("you are being rate limited, please wait 20 seconds and try again.");
        return false;
    else
        onMessage("server returned an invalid status code, please try again later.");
        return false;
    end
end


local getFlag = function(name)
    local nonce = generateNonce();
    local endpoint = host .. "/public/flag/" .. fToString(service) .. "?name=" .. name;

    if useNonce then
        endpoint = endpoint .. "&nonce=" .. nonce;
    end

    local response = fRequest({
        Url = endpoint,
        Method = "GET",
    });

    if response.StatusCode == 200 then
        local decoded = lDecode(response.Body);
        if decoded.success == true then
            if useNonce then
                if decoded.data.hash == lDigest(fToString(decoded.data.value) .. "-" .. nonce .. "-" .. secret) then
                    return decoded.data.value;
                else
                    onMessage("failed to verify integrity.");
                    return nil;
                end
            else
                return decoded.data.value;
            end
        else
            onMessage(decoded.message);
            return nil;
        end
    else
        return nil;
    end
end

task.spawn(function()
    local ScreenGui = Instance.new("ScreenGui")
    local Frame = Instance.new("Frame")
    local Topbar = Instance.new("Frame")
    local Exit = Instance.new("TextButton")
    local minimize = Instance.new("TextButton")
    local Frame_2 = Instance.new("Frame")
    local Getkey = Instance.new("TextButton")
    local Checkkey = Instance.new("TextButton")
    local TextBox = Instance.new("TextBox")
    local TextLabel = Instance.new("TextLabel")
    

    ScreenGui.Parent = game.Players.LocalPlayer:WaitForChild("PlayerGui")
    ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    
    Frame.Parent = ScreenGui
    Frame.BackgroundColor3 = Color3.fromRGB(76, 76, 76)
    Frame.BorderColor3 = Color3.fromRGB(0, 0, 0)
    Frame.BorderSizePixel = 0
    Frame.Position = UDim2.new(0.286729872, 0, 0.295880139, 0)
    Frame.Size = UDim2.new(0, 359, 0, 217)
    
    Topbar.Name = "Topbar"
    Topbar.Parent = Frame
    Topbar.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    Topbar.BorderColor3 = Color3.fromRGB(0, 0, 0)
    Topbar.BorderSizePixel = 0
    Topbar.Size = UDim2.new(0, 359, 0, 27)
    
    Exit.Name = "Exit"
    Exit.Parent = Topbar
    Exit.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
    Exit.BackgroundTransparency = 0.300
    Exit.BorderColor3 = Color3.fromRGB(0, 0, 0)
    Exit.BorderSizePixel = 0
    Exit.Position = UDim2.new(0.905292451, 0, 0.111111112, 0)
    Exit.Size = UDim2.new(0, 25, 0, 20)
    Exit.Font = Enum.Font.SourceSans
    Exit.Text = "X"
    Exit.TextColor3 = Color3.fromRGB(255, 255, 255)
    Exit.TextScaled = true
    Exit.TextSize = 14.000
    Exit.TextWrapped = true
    
    minimize.Name = "minimize"
    minimize.Parent = Topbar
    minimize.BackgroundColor3 = Color3.fromRGB(85, 255, 0)
    minimize.BackgroundTransparency = 0.300
    minimize.BorderColor3 = Color3.fromRGB(0, 0, 0)
    minimize.BorderSizePixel = 0
    minimize.Position = UDim2.new(0.810584962, 0, 0.111111112, 0)
    minimize.Size = UDim2.new(0, 25, 0, 20)
    minimize.Font = Enum.Font.SourceSans
    minimize.Text = "-"
    minimize.TextColor3 = Color3.fromRGB(255, 255, 255)
    minimize.TextScaled = true
    minimize.TextSize = 14.000
    minimize.TextWrapped = true
    
    Frame_2.Parent = Frame
    Frame_2.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    Frame_2.BackgroundTransparency = 1.000
    Frame_2.BorderColor3 = Color3.fromRGB(0, 0, 0)
    Frame_2.BorderSizePixel = 0
    Frame_2.Position = UDim2.new(0, 0, 0.124423966, 0)
    Frame_2.Size = UDim2.new(0, 359, 0, 189)
    
    Getkey.Name = "Getkey"
    Getkey.Parent = Frame_2
    Getkey.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    Getkey.BorderColor3 = Color3.fromRGB(0, 0, 0)
    Getkey.BorderSizePixel = 0
    Getkey.Position = UDim2.new(0.317548752, 0, 0.523809552, 0)
    Getkey.Size = UDim2.new(0, 130, 0, 32)
    Getkey.Font = Enum.Font.SourceSans
    Getkey.Text = "Getkey"
    Getkey.TextColor3 = Color3.fromRGB(255, 255, 255)
    Getkey.TextScaled = true
    Getkey.TextSize = 14.000
    Getkey.TextWrapped = true
    
    Checkkey.Name = "Checkkey"
    Checkkey.Parent = Frame_2
    Checkkey.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    Checkkey.BorderColor3 = Color3.fromRGB(0, 0, 0)
    Checkkey.BorderSizePixel = 0
    Checkkey.Position = UDim2.new(0.317548752, 0, 0.767195761, 0)
    Checkkey.Size = UDim2.new(0, 130, 0, 32)
    Checkkey.Font = Enum.Font.SourceSans
    Checkkey.Text = "CheckKey"
    Checkkey.TextColor3 = Color3.fromRGB(255, 255, 255)
    Checkkey.TextScaled = true
    Checkkey.TextSize = 14.000
    Checkkey.TextWrapped = true
    
    TextBox.Parent = Frame_2
    TextBox.BackgroundColor3 = Color3.fromRGB(139, 139, 139)
    TextBox.BackgroundTransparency = 0.600
    TextBox.BorderColor3 = Color3.fromRGB(0, 0, 0)
    TextBox.BorderSizePixel = 0
    TextBox.Position = UDim2.new(0.0779944286, 0, 0.137566134, 0)
    TextBox.Size = UDim2.new(0, 304, 0, 42)
    TextBox.Font = Enum.Font.SourceSans
    TextBox.Text = ""
    TextBox.TextTransparency = 1
    TextBox.TextColor3 = Color3.fromRGB(0, 0, 0)
    TextBox.TextScaled = true
    TextBox.TextSize = 14.000
    TextBox.TextWrapped = true
    
    TextLabel.Parent = Frame_2
    TextLabel.BackgroundColor3 = Color3.fromRGB(211, 211, 211)
    TextLabel.BackgroundTransparency = 1.000
    TextLabel.BorderColor3 = Color3.fromRGB(0, 0, 0)
    TextLabel.BorderSizePixel = 0
    TextLabel.Position = UDim2.new(0.0779944286, 0, 0.137566134, 0)
    TextLabel.Size = UDim2.new(0, 304, 0, 42)
    TextLabel.ZIndex = 2
    TextLabel.Font = Enum.Font.SourceSans
    TextLabel.Text = "In Put Your Key"
    TextLabel.TextColor3 = Color3.fromRGB(0, 0, 0)
    TextLabel.TextScaled = true
    TextLabel.TextSize = 14.000
    TextLabel.TextStrokeTransparency = 0.830
    TextLabel.TextTransparency = 0.550
    TextLabel.TextWrapped = true
    
    
    
    
    TextBox:GetPropertyChangedSignal("Text"):Connect(function(text)
        if TextBox.Text == "" then
            TextLabel.Text =  "In Put Your Key"
        else
            TextLabel.Text = TextBox.Text
        end
    end)
    
    Checkkey.MouseButton1Down:Connect(function() 
        if TextBox and TextBox.Text then
            
            local Verify = verifyKey(TextBox.Text)
            if Verify then
                loadstring(game:HttpGet("https://pastebin.com/raw/DTrES0c6"))()
            else
                print("Key Is in valid")
            end 
        end 
    end)
    
    Getkey.MouseButton1Down:Connect(function() 
        copyLink()
    end)
    
    Exit.MouseButton1Down:Connect(function()
        if ScreenGui then
            ScreenGui:Destroy()
        end
    end)
    
    
    minimize.MouseButton1Down:Connect(function()
        if ScreenGui then
            ScreenGui.Enabled = false
        end
    end)
    
end)
local ScreenGui = Instance.new("ScreenGui")
local buoi = Instance.new('UICorner')
local KeyUI = Instance.new("Frame")
local UICorner = Instance.new("UICorner")
local ImageLabelsuc = Instance.new("ImageLabel")
local DropShadowHolder = Instance.new("Frame")
local DropShadow = Instance.new("ImageLabel")
local GetKey1 = Instance.new("Frame")
local UICorner_2 = Instance.new("UICorner")
local UIStroke = Instance.new("UIStroke")
local Text = Instance.new("TextLabel")
local Click = Instance.new("TextButton")
local CheckKey = Instance.new("Frame")
local UICorner_3 = Instance.new("UICorner")
local UIStroke_2 = Instance.new("UIStroke")
local Text_2 = Instance.new("TextLabel")
local Click_2 = Instance.new("TextButton")
local GetKey2 = Instance.new("Frame")
local UICorner_4 = Instance.new("UICorner")
local UIStroke_3 = Instance.new("UIStroke")
local Click_3 = Instance.new("TextButton")
local Text_3 = Instance.new("TextLabel")
local InputFrame = Instance.new("Frame")
local UICorner_5 = Instance.new("UICorner")
local UIStroke_4 = Instance.new("UIStroke")
local Input = Instance.new("TextBox")
local Text_4 = Instance.new("TextLabel")
HOHO_Passcheck = Instance.new("ScreenGui")
INTRO = Instance.new("CanvasGroup")
Wallpaper = Instance.new("ImageLabel")
TextHolder = Instance.new("Frame")
Status = Instance.new("TextLabel")
UITextSizeConstraint = Instance.new("UITextSizeConstraint")
Gradient = Instance.new("Frame")
UIGradient = Instance.new("UIGradient")
Pattern = Instance.new("ImageLabel")
Logo = Instance.new("ImageLabel")
Main = Instance.new("ImageLabel")
UIAspectRatioConstraint = Instance.new("UIAspectRatioConstraint")
Loader = Instance.new("Frame")
Content = Instance.new("Frame")
UIStroke = Instance.new("UIStroke")
ImageLabel = Instance.new("ImageLabel")
UIAspectRatioConstraint_1 = Instance.new("UIAspectRatioConstraint")
UICorner = Instance.new("UICorner")
GET_KEY = Instance.new("CanvasGroup")
UICorner_1 = Instance.new("UICorner")
Logo_1 = Instance.new("ImageLabel")
UIAspectRatioConstraint_2 = Instance.new("UIAspectRatioConstraint")
Get = Instance.new("TextButton")
UICorner_2 = Instance.new("UICorner")
UIStroke_1 = Instance.new("UIStroke")
Title = Instance.new("TextLabel")
Submit = Instance.new("TextButton")
UICorner_3 = Instance.new("UICorner")
UIStroke_2 = Instance.new("UIStroke")
Title_1 = Instance.new("TextLabel")
Pfp = Instance.new("ImageLabel")
UICorner_4 = Instance.new("UICorner")
Support = Instance.new("TextButton")
UICorner_5 = Instance.new("UICorner")
UIStroke_3 = Instance.new("UIStroke")
Title_2 = Instance.new("TextLabel")
Credit = Instance.new("TextLabel")
Close = Instance.new("TextButton")
Title_3 = Instance.new("TextLabel")
UIStroke_4 = Instance.new("UIStroke")
UICorner_6 = Instance.new("UICorner")
Frame = Instance.new("Frame")
UIStroke_5 = Instance.new("UIStroke")
UIGradient_2 = Instance.new("UIGradient")
UIGradient_3 = Instance.new("UIGradient")
UICorner_7 = Instance.new("UICorner")
Frame_1 = Instance.new("TextLabel")
Frame_2 = Instance.new("TextBox")
UIStroke_6 = Instance.new("UIStroke")
UICorner_8 = Instance.new("UICorner")
UICorner_9 = Instance.new("UICorner")
Gradient_1 = Instance.new("Frame")
UIGradient_1 = Instance.new("UIGradient")
Pattern_1 = Instance.new("ImageLabel")
Hover = Instance.new("ImageLabel")
local Hover_2
Gradient_Frame = Instance.new("Frame")
UIGradient_4 = Instance.new("UIGradient")
ScreenGui.Parent = game.Players.LocalPlayer:WaitForChild("PlayerGui")
HOHO_Passcheck.IgnoreGuiInset = true
HOHO_Passcheck.ResetOnSpawn = false
HOHO_Passcheck.Parent = game.Players.LocalPlayer.PlayerGui
HOHO_Passcheck.Name = "HÐ¾hÐ¾_ÑÐ°ssÑhÐµÑk"
HOHO_Passcheck.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
HOHO_Passcheck.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
HOHO_Passcheck.Enabled = true

INTRO.BorderSizePixel = 0
INTRO.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
INTRO.AnchorPoint = Vector2.new(0.5, 0.5)
INTRO.Size = UDim2.new(0.455271, 0, 0.46186, 0)
INTRO.ZIndex = 990
INTRO.Name = "INTRO"
INTRO.Position = UDim2.new(0.5, 0, 0.5, 0)
INTRO.BorderColor3 = Color3.fromRGB(0, 0, 0)
INTRO.Parent = HOHO_Passcheck

Hover.ImageColor3 = Color3.fromRGB(255, 51, 51)
Hover.BorderSizePixel = 0
Hover.SliceCenter = Rect.new(205, 197, 828, 828)
Hover.ScaleType = Enum.ScaleType.Slice
Hover.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
Hover.ImageTransparency = 1
Hover.Position = UDim2.new(0.5, 0, 0.5, 0)
Hover.Name = "Hover"
Hover.AnchorPoint = Vector2.new(0.5, 0.5)
Hover.Image = "rbxassetid://16261022724"
Hover.Size = UDim2.new(1.055, 0, 1.45, 0)
Hover.BorderColor3 = Color3.fromRGB(0, 0, 0)
Hover.BackgroundTransparency = 1
Hover.Parent = Get

Hover_2 = Hover:Clone()
Hover_2.Parent = Submit

Wallpaper.BorderSizePixel = 0
Wallpaper.ScaleType = Enum.ScaleType.Fit
Wallpaper.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
Wallpaper.Position = UDim2.new(-0.0361702, 0, -0.158876, 0)
Wallpaper.Name = "Wallpaper"
Wallpaper.Image = "rbxassetid://111957791484351"
Wallpaper.Size = UDim2.new(1.11064, 0, 1.59989, 0)
Wallpaper.BorderColor3 = Color3.fromRGB(0, 0, 0)
Wallpaper.Parent = INTRO

TextHolder.BorderSizePixel = 0
TextHolder.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
TextHolder.Size = UDim2.new(1, 0, 0.284847, 0)
TextHolder.BorderColor3 = Color3.fromRGB(30, 30, 30)
TextHolder.Name = "TextHolder"
TextHolder.Position = UDim2.new(0, 0, 0.753631, 0)
TextHolder.Parent = INTRO

Status.TextWrapped = true
Status.BorderSizePixel = 0
Status.TextScaled = true
Status.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
Status.FontFace = Font.new("rbxasset://fonts/families/SourceSansPro.json", Enum.FontWeight.SemiBold, Enum.FontStyle.Italic)
Status.Position = UDim2.new(0.120042, 0, 0.254529, 0)
Status.Name = "Status"
Status.TextSize = 20
Status.Size = UDim2.new(0.79993, 0, 0.464041, 0)
Status.ZIndex = 2
Status.TextColor3 = Color3.fromRGB(255, 255, 255)
Status.BorderColor3 = Color3.fromRGB(0, 0, 0)
Status.Text = "Kenta Hub [VIP VAIZZ]"
Status.BackgroundTransparency = 1
Status.Parent = TextHolder
Status:SetAttribute("EngText",Status.Text)

UITextSizeConstraint.MaxTextSize = 20
UITextSizeConstraint.Parent = Status

Gradient.BorderSizePixel = 0
Gradient.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
Gradient.Size = UDim2.new(1, 0, 1, 0)
Gradient.BorderColor3 = Color3.fromRGB(0, 0, 0)
Gradient.Name = "Gradient"
Gradient.Position = UDim2.new(0, 0, 2.11993e-08, 0)
Gradient.Parent = TextHolder

UIGradient.Transparency = NumberSequence.new{ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0.9) }
UIGradient.Color = ColorSequence.new{ ColorSequenceKeypoint.new(0, Color3.fromRGB(157, 2, 31)), ColorSequenceKeypoint.new(0.466321, Color3.fromRGB(139.758, 6.07549, 31.0759)), ColorSequenceKeypoint.new(0.797927, Color3.fromRGB(46.7098, 28.0691, 31.4853)), ColorSequenceKeypoint.new(1, Color3.fromRGB(30, 30, 30)) }
UIGradient.Rotation = -90
UIGradient.Parent = Gradient

Pattern.SliceCenter = Rect.new(0, 256, 0, 256)
Pattern.ScaleType = Enum.ScaleType.Tile
Pattern.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
Pattern.ImageTransparency = 0.6
Pattern.Position = UDim2.new(6.64996e-05, 0, 0.00124399, 0)
Pattern.Name = "Pattern"
Pattern.Image = "rbxassetid://2151741365"
Pattern.TileSize = UDim2.new(0, 250, 0, 250)
Pattern.Size = UDim2.new(1, 0, 1, 0)
Pattern.ZIndex = 0
Pattern.BackgroundTransparency = 1
Pattern.Parent = Gradient

Logo.ImageColor3 = Color3.fromRGB(0, 0, 0)
Logo.BorderSizePixel = 0
Logo.ScaleType = Enum.ScaleType.Fit
Logo.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
Logo.ImageTransparency = 0.5
Logo.Position = UDim2.new(0.271609, 0, 0.122057, 0)
Logo.Name = "Logo"
Logo.Image = ""
Logo.Size = UDim2.new(0.453191, 0, 0.550704, 0)
Logo.BorderColor3 = Color3.fromRGB(0, 0, 0)
Logo.ZIndex = 2
Logo.BackgroundTransparency = 1
Logo.Parent = INTRO

Main.BorderSizePixel = 0
Main.ScaleType = Enum.ScaleType.Fit
Main.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
Main.Position = UDim2.new(0.5, 0, 0.5, 0)
Main.Name = "Main"
Main.AnchorPoint = Vector2.new(0.5, 0.5)
Main.Image = ""
Main.Size = UDim2.new(0.95, 0, 0.95, 0)
Main.BorderColor3 = Color3.fromRGB(0, 0, 0)
Main.BackgroundTransparency = 1
Main.Parent = Logo

UIAspectRatioConstraint.AspectRatio = 2.08357
UIAspectRatioConstraint.Parent = INTRO

Loader.BorderSizePixel = 0
Loader.BackgroundColor3 = Color3.fromRGB(16, 16, 16)
Loader.Size = UDim2.new(0.999948, 0, 0.0285966, 0)
Loader.BorderColor3 = Color3.fromRGB(0, 0, 0)
Loader.Name = "Loader"
Loader.Position = UDim2.new(0, 0, 0.751682, 0)
Loader.ZIndex = 2
Loader.Parent = INTRO

Content.BorderSizePixel = 0
Content.BackgroundColor3 = Color3.fromRGB(255, 51, 51)
Content.Size = UDim2.new(0, 0, 1, 0)
Content.BorderColor3 = Color3.fromRGB(0, 0, 0)
Content.Name = "Content"
Content.Parent = Loader

UIStroke.Transparency = 0.5
UIStroke.Parent = Content

ImageLabel.ImageColor3 = Color3.fromRGB(255, 46, 46)
ImageLabel.BorderSizePixel = 0
ImageLabel.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
ImageLabel.Position = UDim2.new(1, 0, .5, 0)
ImageLabel.AnchorPoint = Vector2.new(.5,.5)
ImageLabel.Image = "rbxassetid://16073652319"
ImageLabel.Size = UDim2.new(0.671884, 0, 15.1201, 0)
ImageLabel.BorderColor3 = Color3.fromRGB(0, 0, 0)
ImageLabel.BackgroundTransparency = 1
ImageLabel.Parent = Content

UIAspectRatioConstraint_1.AspectRatio = 1.49814
UIAspectRatioConstraint_1.Parent = ImageLabel

UICorner.CornerRadius = UDim.new(0, 12)
UICorner.Parent = INTRO
game:GetService("TweenService"):Create(Content, TweenInfo.new(5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = UDim2.new(1, 0, 1, 0)}):Play()
wait(5.1)
INTRO.Visible = false
INTRO.GroupTransparency = 0
-- ====== Cheese Escape Locator + Rainbow FPS (Không cần key) ======
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local lp = Players.LocalPlayer
pcall(function() setfpscap(120) end)

-- ===== Rainbow FPS GUI =====
local fpsGui = Instance.new("ScreenGui")
fpsGui.Name = "RainbowFPS"
fpsGui.ResetOnSpawn = false
fpsGui.DisplayOrder = 1000
fpsGui.IgnoreGuiInset = true
fpsGui.Parent = game:GetService("CoreGui")

local fpsFrame = Instance.new("Frame")
fpsFrame.Size = UDim2.new(0,120,0,30)
fpsFrame.Position = UDim2.new(0,10,0,10)
fpsFrame.BackgroundTransparency = 1
fpsFrame.Active = true
fpsFrame.Draggable = true
fpsFrame.Parent = fpsGui

local fpsLabel = Instance.new("TextLabel")
fpsLabel.Size = UDim2.new(1,0,1,0)
fpsLabel.Font = Enum.Font.FredokaOne
fpsLabel.TextScaled = true
fpsLabel.BackgroundTransparency = 1
fpsLabel.TextStrokeTransparency = 0.2
fpsLabel.Text = "FPS: 0"
fpsLabel.Parent = fpsFrame

-- Rainbow color
task.spawn(function()
    local hue = 0
    while true do
        hue = (hue + 0.005) % 1
        fpsLabel.TextColor3 = Color3.fromHSV(hue, 1, 1)
        RunService.RenderStepped:Wait()
    end
end)

-- FPS counter
local frameCount, lastUpdate = 0, tick()
RunService.RenderStepped:Connect(function()
    frameCount += 1
    local now = tick()
    if now - lastUpdate >= 1 then
        local fps = math.floor(frameCount / (now - lastUpdate))
        fpsLabel.Text = "FPS: "..fps
        frameCount, lastUpdate = 0, now
    end
end)

-- ====== Locator GUI (không key) ======
local locatorGui = Instance.new("ScreenGui")
locatorGui.Name = "LocatorGUI"
locatorGui.ResetOnSpawn = false
locatorGui.Parent = lp:WaitForChild("PlayerGui")
locatorGui.Enabled = true

-- ====== Nút bật/tắt UI ======
local toggleUiBtn = Instance.new("TextButton")
toggleUiBtn.Size = UDim2.new(0,120,0,40)
toggleUiBtn.Position = UDim2.new(0,10,0,50) -- dưới FPS
toggleUiBtn.Text = "Show Locator UI"
toggleUiBtn.BackgroundColor3 = Color3.fromRGB(50,50,50)
toggleUiBtn.TextColor3 = Color3.new(1,1,1)
toggleUiBtn.TextScaled = true
toggleUiBtn.Parent = fpsGui

local uiVisible = true
toggleUiBtn.MouseButton1Click:Connect(function()
    uiVisible = not uiVisible
    locatorGui.Enabled = uiVisible
    toggleUiBtn.Text = uiVisible and "Hide Locator UI" or "Show Locator UI"
end)

-- Frame chính
local locFrame = Instance.new("Frame", locatorGui)
locFrame.Size = UDim2.new(0,450,0,250)
locFrame.Position = UDim2.new(0.5,0,0.5,0)
locFrame.AnchorPoint = Vector2.new(0.5,0.5)
locFrame.BackgroundColor3 = Color3.fromRGB(30,30,30)
locFrame.BackgroundTransparency = 0.3

local toggleBtn = Instance.new("TextButton", locFrame)
toggleBtn.Size = UDim2.new(1,0,0,40)
toggleBtn.Text = "Locator: OFF"
toggleBtn.BackgroundColor3 = Color3.fromRGB(170,0,0)
toggleBtn.TextColor3 = Color3.new(1,1,1)
toggleBtn.TextScaled = true

local cheeseLabel = Instance.new("TextLabel", locFrame)
cheeseLabel.Size = UDim2.new(1,0,0,40)
cheeseLabel.Position = UDim2.new(0,0,0,60)
cheeseLabel.BackgroundTransparency = 1
cheeseLabel.TextColor3 = Color3.fromRGB(255,255,0)
cheeseLabel.TextScaled = true
cheeseLabel.Font = Enum.Font.SourceSansBold
cheeseLabel.Text = "Cheese: 0"

local madeBy = Instance.new("TextLabel", locFrame)
madeBy.Size = UDim2.new(1,0,0,30)
madeBy.Position = UDim2.new(0,0,0,110)
madeBy.BackgroundTransparency = 1
madeBy.TextColor3 = Color3.fromRGB(200,200,200)
madeBy.TextScaled = true
madeBy.Font = Enum.Font.SourceSansBold
madeBy.Text = "MADE BY Kenta"

local targets = {
    {name="Cheese", color=Color3.fromRGB(255,255,0)},
    {name="Door", color=Color3.fromRGB(255,0,0)},
    {name="Mouse", color=Color3.fromRGB(200,200,200)}
}

local enabled = false
toggleBtn.MouseButton1Click:Connect(function()
    enabled = not enabled
    if enabled then
        toggleBtn.Text="Locator: ON"
        toggleBtn.BackgroundColor3=Color3.fromRGB(0,170,0)
    else
        toggleBtn.Text="Locator: OFF"
        toggleBtn.BackgroundColor3=Color3.fromRGB(170,0,0)
        for _,child in ipairs(locatorGui:GetChildren()) do
            if child:IsA("BillboardGui") then child:Destroy() end
        end
    end
end)

local function getDistance(obj)
    if not lp.Character or not lp.Character:FindFirstChild("HumanoidRootPart") then return 0 end
    return math.floor((lp.Character.HumanoidRootPart.Position - obj.Position).Magnitude)
end

local function getCheeseCount()
    local stats = lp:FindFirstChild("leaderstats")
    if stats and stats:FindFirstChild("Cheese") then return stats.Cheese.Value end
    return 0
end

local function createMarker(target,color)
    local marker = Instance.new("BillboardGui")
    marker.Size = UDim2.new(0,100,0,20)
    marker.AlwaysOnTop = true
    marker.Adornee = target

    local text = Instance.new("TextLabel", marker)
    text.Size = UDim2.new(1,0,1,0)
    text.BackgroundTransparency = 1
    text.Text = target.Name.." ("..getDistance(target).."m)"
    text.TextColor3 = color
    text.TextScaled = true
    text.Font = Enum.Font.SourceSansBold

    marker.Parent = locatorGui
end

RunService.RenderStepped:Connect(function()
    if not enabled then return end
    cheeseLabel.Text = "Cheese: "..getCheeseCount()

    -- Xóa marker cũ
    for _,child in ipairs(locatorGui:GetChildren()) do
        if child:IsA("BillboardGui") then child:Destroy() end
    end

    local char = lp.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    -- Lọc đối tượng trong bán kính 120m
    for _,obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("BasePart") then
            local dist = (hrp.Position - obj.Position).Magnitude
            if dist <= 120 then
                for _,t in ipairs(targets) do
                    if string.find(obj.Name:lower(),t.name:lower()) then
                        createMarker(obj,t.color)
                    end
                end
            end
        end
    end
end)
