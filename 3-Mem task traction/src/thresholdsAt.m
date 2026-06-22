function th = thresholdsAt(k, modelCfg)
if k < modelCfg.earlyLimit
    th = modelCfg.earlyThresholds;
else
    th = modelCfg.lateThresholds;
end
if isempty(th)
    th = [modelCfg.thresholdLow, modelCfg.thresholdHigh];
end
end
