function out = drawBoxes(img, boxes, color, lw)
if size(img,3) == 1
    out = repmat(im2uint8(img), [1 1 3]);
else
    out = im2uint8(img);
end
if isempty(boxes)
    return;
end
boxes = round(double(boxes));
color = uint8(color(:).');
lw = max(1, round(lw));
H = size(out,1); W = size(out,2);
for i = 1:size(boxes,1)
    x1 = max(1, boxes(i,1)+1);
    y1 = max(1, boxes(i,2)+1);
    x2 = min(W, boxes(i,1)+boxes(i,3));
    y2 = min(H, boxes(i,2)+boxes(i,4));
    if x2 < x1 || y2 < y1, continue; end
    for t = 0:lw-1
        ya = min(H, y1+t); yb = max(1, y2-t);
        xa = min(W, x1+t); xb = max(1, x2-t);
        out(ya, x1:x2, :) = repmat(reshape(color,1,1,3), [1, x2-x1+1, 1]);
        out(yb, x1:x2, :) = repmat(reshape(color,1,1,3), [1, x2-x1+1, 1]);
        out(y1:y2, xa, :) = repmat(reshape(color,1,1,3), [y2-y1+1, 1, 1]);
        out(y1:y2, xb, :) = repmat(reshape(color,1,1,3), [y2-y1+1, 1, 1]);
    end
end
end
