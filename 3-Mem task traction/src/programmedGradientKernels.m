function K = programmedGradientKernels(gradCfg)
g0 = gradCfg.gLow;
g1 = gradCfg.gHigh;
map = @(A) g0 + (g1 - g0) .* A;
K.xP = map([1 0; 0 0]);
K.xM = map([0 0; 0 1]);
K.yP = map([0 1; 0 0]);
K.yM = map([0 0; 1 0]);
end
