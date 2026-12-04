local p=game.Players.LocalPlayer
local output=Instance.new('StringValue');output.Name='FeedbackMovementTrace';output.Parent=p.PlayerScripts
local rows={};local current;local started;local start;local reversing
local function publish()output.Value=game:GetService('HttpService'):JSONEncode(rows)end
p:GetAttributeChangedSignal('MovementQACase'):Connect(function()
 local name=p:GetAttribute('MovementQACase');if not name then current=nil;publish();return end
 current={name=name,maxSpeed=0,maxJumpY=0,states={},reverseDelay=-1};started=os.clock();start=p.Character.HumanoidRootPart.Position;rows[#rows+1]=current;reversing=nil
end)
game:GetService('UserInputService').InputBegan:Connect(function(input)
 if current and current.name=='Counterstrafe' and input.KeyCode==Enum.KeyCode.A then reversing=os.clock()end
end)
game:GetService('RunService').Heartbeat:Connect(function()
 if not current then return end
 local c=p.Character;local root=c and c:FindFirstChild('HumanoidRootPart');if not root then return end
 local velocity=root.AssemblyLinearVelocity;local flat=Vector3.new(velocity.X,0,velocity.Z)
 current.maxSpeed=math.max(current.maxSpeed,flat.Magnitude);current.maxJumpY=math.max(current.maxJumpY,velocity.Y)
 current.speed=flat.Magnitude;current.distance=(Vector3.new(root.Position.X,0,root.Position.Z)-Vector3.new(start.X,0,start.Z)).Magnitude;current.duration=os.clock()-started
 local state=c:GetAttribute('LocalMovementState') or 'none';current.states[state]=(current.states[state] or 0)+1
 if reversing and current.reverseDelay<0 and workspace.CurrentCamera.CFrame:VectorToObjectSpace(velocity).X<-.2 then current.reverseDelay=os.clock()-reversing end
 publish()
end)
