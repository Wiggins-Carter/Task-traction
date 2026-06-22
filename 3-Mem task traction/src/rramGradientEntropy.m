function H = rramGradientEntropy(img, mask, gradCfg)
img = im2double(img);
mask = logical(mask);
if ~any(mask(:))
    H = 0;
    return;
end
[y, x] = find(mask);
y1 = max(1, min(y) - 1); y2 = min(size(img, 1), max(y) + 1);
x1 = max(1, min(x) - 1); x2 = min(size(img, 2), max(x) + 1);
img = img(y1:y2, x1:x2);
mask = mask(y1:y2, x1:x2);

G = rramGradientMap(img, gradCfg);
if isempty(G)
    H = 0;
    return;
end
mask = mask(1:size(G, 1), 1:size(G, 2));
v = G(mask);
v = v(isfinite(v));
if numel(v) < 2 || max(v) <= min(v)
    H = 0;
    return;
end
c = histcounts(v, gradCfg.binCount);
c = c(c > 0);
p = c ./ sum(c);
H = -sum(p .* log2(p));
end
