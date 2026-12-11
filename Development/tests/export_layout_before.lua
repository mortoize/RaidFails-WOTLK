return function(text,width,height)
local w,h=width-16,height-58
local lines=0;local chars=math.max(8,math.floor((w-42)/8));for line in (text.."\n"):gmatch("(.-)\n") do lines=lines+math.max(1,math.ceil(#line/chars)) end;
return math.max(h,lines*18+30),lines
end
