function out = shiftBoxes(boxes, dxy, pad, imageSize)
if isempty(boxes)
    out = zeros(0,4);
    return;
end
boxes = double(boxes);
H = imageSize(1); W = imageSize(2);
out = boxes;
out(:,1) = boxes(:,1) + dxy(1) - pad;
out(:,2) = boxes(:,2) + dxy(2) - pad;
out(:,3) = boxes(:,3) + 2 * pad;
out(:,4) = boxes(:,4) + 2 * pad;
for i = 1:size(out,1)
    x1 = max(0, min(W-1, out(i,1)));
    y1 = max(0, min(H-1, out(i,2)));
    x2 = max(x1+1, min(W, out(i,1)+out(i,3)));
    y2 = max(y1+1, min(H, out(i,2)+out(i,4)));
    out(i,:) = [x1 y1 x2-x1 y2-y1];
end
out = round(out);
end
