local R=game:GetService('ReplicatedFirst');local P=game:GetService('Players').LocalPlayer
local gui=Instance.new('ScreenGui');gui.Name='BreaklineLoading';gui.IgnoreGuiInset=true;gui.DisplayOrder=10000;gui.ResetOnSpawn=false
local bg=Instance.new('Frame');bg.Size=UDim2.fromScale(1,1);bg.BackgroundColor3=Color3.fromRGB(10,15,20);bg.BorderSizePixel=0;bg.Parent=gui
local title=Instance.new('TextLabel');title.AnchorPoint=Vector2.new(.5,.5);title.Position=UDim2.fromScale(.5,.46);title.Size=UDim2.fromScale(.8,.15);title.BackgroundTransparency=1;title.Text='BREAKLINE';title.TextColor3=Color3.fromRGB(241,240,230);title.Font=Enum.Font.GothamBlack;title.TextScaled=true;title.Parent=bg
local limit=Instance.new('UITextSizeConstraint');limit.MaxTextSize=82;limit.Parent=title
local track=Instance.new('Frame');track.Size=UDim2.fromScale(.15,.003);track.Position=UDim2.fromScale(.425,.6);track.BackgroundColor3=Color3.fromRGB(49,57,62);track.BorderSizePixel=0;track.Parent=bg
local bar=Instance.new('Frame');bar.Size=UDim2.fromScale(.1,1);bar.BackgroundColor3=Color3.fromRGB(239,119,62);bar.BorderSizePixel=0;bar.Parent=track
gui.Parent=P:WaitForChild('PlayerGui');R:RemoveDefaultLoadingScreen()
local started=os.clock();local Run=game:GetService('RunService');local conn=Run.RenderStepped:Connect(function()bar.Size=UDim2.fromScale(math.min(.92,.12+(os.clock()-started)*.15),1)end)
if not game:IsLoaded()then game.Loaded:Wait()end
local lobby=P.PlayerGui:WaitForChild('Breakline');while not lobby:GetAttribute('Ready')do lobby:GetAttributeChangedSignal('Ready'):Wait()end
conn:Disconnect();bar.Size=UDim2.fromScale(1,1);task.wait(.15);gui:Destroy()
