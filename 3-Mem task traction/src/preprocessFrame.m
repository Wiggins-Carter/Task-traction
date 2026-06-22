function out = preprocessFrame(img, cfg)
img = cropLocal(img, cfg.region.upperLeft, cfg.region.lowerRight);
if size(img, 3) > 1
    img = rgb2gray(img);
end
img = im2double(img);
bh = cfg.downsample.block(1);
bw = cfg.downsample.block(2);
[h, w] = size(img);
hb = floor(h / bh);
wb = floor(w / bw);
img = img(1:hb * bh, 1:wb * bw);
img = reshape(img, bh, hb, bw, wb);
out = squeeze(mean(mean(img, 1), 3));
end

function img = cropLocal(img, ul, lr)
h = size(img, 1);
w = size(img, 2);
y1 = max(1, ul(1));
x1 = max(1, ul(2));
y2 = min(h, lr(1));
x2 = min(w, lr(2));
img = img(y1:y2, x1:x2, :);
end
