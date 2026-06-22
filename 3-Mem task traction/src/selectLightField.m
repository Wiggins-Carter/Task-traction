function [selected, choice] = selectLightField(s0, dop, mask, featureCfg)
modeName = lower(featureCfg.mode);
s0g = normalizeFrame(s0);
dopg = normalizeFrame(dop);

switch modeName
    case 'force_s0'
        selected = s0g; choice = 'S0';
    case 'force_dop'
        selected = dopg; choice = 'DOP';
    otherwise
        hS0 = rramGradientEntropy(s0g, mask, featureCfg.gradient);
        hDOP = rramGradientEntropy(dopg, mask, featureCfg.gradient);
        if hDOP >= hS0
            selected = dopg; choice = 'DOP';
        else
            selected = s0g; choice = 'S0';
        end
end
end

function img = normalizeFrame(img)
if size(img, 3) > 1
    img = rgb2gray(img);
end
img = im2double(img);
end
