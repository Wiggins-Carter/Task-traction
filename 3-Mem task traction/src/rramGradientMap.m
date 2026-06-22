function G = rramGradientMap(img, gradCfg)
img = double(img) * gradCfg.readVoltage;
if size(img, 1) < 2 || size(img, 2) < 2
    G = [];
    return;
end
K = programmedGradientKernels(gradCfg);
IxP = rramRead2(img, K.xP);
IxM = rramRead2(img, K.xM);
IyP = rramRead2(img, K.yP);
IyM = rramRead2(img, K.yM);
G = hypot(IxP - IxM, IyP - IyM);
end

function I = rramRead2(V, G)
I = V(1:end-1, 1:end-1) .* G(1,1) + ...
    V(1:end-1, 2:end)   .* G(1,2) + ...
    V(2:end,   1:end-1) .* G(2,1) + ...
    V(2:end,   2:end)   .* G(2,2);
end
