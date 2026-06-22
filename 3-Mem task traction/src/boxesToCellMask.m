function mask = boxesToCellMask(boxes, cellSize, imageSize)
mask = false(cellSize(1), cellSize(2));
if isempty(boxes)
    return;
end
[y0, y1] = axisBlocks(imageSize(1), cellSize(1));
[x0, x1] = axisBlocks(imageSize(2), cellSize(2));
boxes = double(boxes);
for i = 1:size(boxes, 1)
    bx0 = boxes(i,1) + 1;
    by0 = boxes(i,2) + 1;
    bx1 = boxes(i,1) + boxes(i,3);
    by1 = boxes(i,2) + boxes(i,4);
    cx = x1 >= bx0 & x0 <= bx1;
    cy = y1 >= by0 & y0 <= by1;
    mask(cy, cx) = true;
end
end
