local H=game:GetService("HttpService")
local function r(n) return math.floor(n*1000+0.5)/1000 end
local function ns(s) local t={} for _,k in ipairs(s.Keypoints) do table.insert(t,{r(k.Time),r(k.Value),r(k.Envelope)}) end return t end
local function cs(s) local t={} for _,k in ipairs(s.Keypoints) do table.insert(t,{r(k.Time),"#"..k.Value:ToHex()}) end return t end
local function val(v)
 local t=typeof(v)
 if t=="NumberSequence" then return ns(v) elseif t=="ColorSequence" then return cs(v) elseif t=="NumberRange" then return {r(v.Min),r(v.Max)}
 elseif t=="number" then return r(v) elseif t=="boolean" or t=="string" then return v
 elseif t=="EnumItem" then return v.Name
 elseif t=="Vector3" then return {r(v.X),r(v.Y),r(v.Z)} elseif t=="Vector2" then return {r(v.X),r(v.Y)}
 elseif t=="Color3" then return "#"..v:ToHex()
 elseif t=="CFrame" then local x,y,z=v:ToEulerAnglesXYZ() return {r(v.X),r(v.Y),r(v.Z),r(math.deg(x)),r(math.deg(y)),r(math.deg(z))} end
 return tostring(v) end
local PE={"Texture","Rate","Lifetime","Speed","Acceleration","Drag","VelocityInheritance","SpreadAngle","Size","Transparency","Color","Rotation","RotSpeed","LightEmission","LightInfluence","Squash","Orientation","EmissionDirection","Shape","ShapeStyle","ShapeInOut","ShapePartial","FlipbookLayout","FlipbookMode","FlipbookFramerate","FlipbookStartRandom","LockedToPart","ZOffset","TimeScale","Enabled","Brightness"}
local BM={"Texture","Width0","Width1","Color","Transparency","LightEmission","LightInfluence","CurveSize0","CurveSize1","Segments","FaceCamera","TextureMode","TextureLength","TextureSpeed","Enabled","ZOffset"}
local TR={"Texture","Color","Transparency","WidthScale","Lifetime","MinLength","LightEmission","LightInfluence","FaceCamera","TextureMode","TextureLength","Enabled"}
local function lc(p) return p:sub(1,1):lower()..p:sub(2) end
local function props(o,list,rec) for _,p in ipairs(list) do local ok,v=pcall(function() return o[p] end) if ok and v~=nil then
  if p=="Texture" then rec.tex=tostring(v):match("%d+") or tostring(v) else rec[lc(p)]=val(v) end end end end
local function dump(root,name)
 local rootCF=root:IsA("BasePart") and root.CFrame or (root:IsA("Model") and root:GetPivot()) or CFrame.new()
 local list={}
 for _,d in ipairs(root:GetDescendants()) do
  local rec={path=d:GetFullName():sub(#root:GetFullName()+2),class=d.ClassName}
  local keep=true
  if d:IsA("ParticleEmitter") then props(d,PE,rec)
   local par=d.Parent
   if par:IsA("Attachment") then rec.at=val(rootCF:PointToObjectSpace(par.WorldPosition)) local rr=rootCF:ToObjectSpace(par.WorldCFrame) local x,y,z=rr:ToEulerAnglesXYZ() rec.rot={r(math.deg(x)),r(math.deg(y)),r(math.deg(z))} rec.up=val(rr.UpVector) elseif par:IsA("BasePart") then rec.at=val(rootCF:PointToObjectSpace(par.Position)) local rr=rootCF:ToObjectSpace(par.CFrame) local x,y,z=rr:ToEulerAnglesXYZ() rec.rot={r(math.deg(x)),r(math.deg(y)),r(math.deg(z))} rec.up=val(rr.UpVector) rec.partSize=val(par.Size) end
  elseif d:IsA("Beam") then props(d,BM,rec) rec.a0=d.Attachment0 and val(rootCF:PointToObjectSpace(d.Attachment0.WorldPosition)) rec.a1=d.Attachment1 and val(rootCF:PointToObjectSpace(d.Attachment1.WorldPosition))
  elseif d:IsA("Trail") then props(d,TR,rec)
  elseif d:IsA("BasePart") and not (d.Name=="Torso" or d.Name:find("Arm") or d.Name:find("Leg") or d.Name=="Head" or d.Name=="HumanoidRootPart") then rec.size=val(d.Size) rec.cf=val(rootCF:ToObjectSpace(d.CFrame)) rec.material=val(d.Material) rec.color=val(d.Color) rec.transparency=val(d.Transparency) if d:IsA("MeshPart") then rec.meshId=tostring(d.MeshId):match("%d+") rec.texId=tostring(d.TextureID):match("%d+") end
  elseif d:IsA("SpecialMesh") then rec.meshId=tostring(d.MeshId):match("%d+") rec.scale=val(d.Scale) rec.meshType=val(d.MeshType) rec.texId=tostring(d.TextureId):match("%d+")
  elseif d:IsA("Light") then rec.color=val(d.Color) rec.brightness=val(d.Brightness) rec.range=val(d.Range)
  elseif d:IsA("Highlight") then rec.fill=val(d.FillColor) rec.fillT=val(d.FillTransparency) rec.outline=val(d.OutlineColor) rec.outlineT=val(d.OutlineTransparency)
  elseif d:IsA("LuaSourceContainer") then rec.source=d.Source
  else keep=false end
  if keep then
   local a=d:GetAttributes() local has=false local at={} for k,v in pairs(a) do at[k]=val(v) has=true end if has then rec.attrs=at end
   table.insert(list,rec) end
 end
 local ra={} for k,v in pairs(root:GetAttributes()) do ra[k]=val(v) end
 local body=H:JSONEncode({name=name,root=root:GetFullName(),rootAttrs=ra,items=list})
 local ok=pcall(function() return H:RequestAsync({Url="http://127.0.0.1:8766/"..name..".json",Method="POST",Body=body}) end)
 return name..": "..#body.." "..tostring(ok)
end
return dump
