function mask = roiUnionMask(boxA, boxB, imageSize, fallbackFull)
boxes = [sanitizeBoxes(boxA); sanitizeBoxes(boxB)];
if isempty(boxes)
    if fallbackFull
        mask = true(imageSize(1), imageSize(2));
    else
        mask = false(imageSize(1), imageSize(2));
    end
    return;
end
mask = boxesToMask(boxes, imageSize);
if ~any(mask(:)) && fallbackFull
    mask = true(imageSize(1), imageSize(2));
end
end

function boxes = sanitizeBoxes(boxes)
if isempty(boxes)
    boxes = zeros(0, 4);
    return;
end
boxes = double(boxes);
if size(boxes, 2) > 4
    boxes = boxes(:, 1:4);
end
if size(boxes, 2) ~= 4
    boxes = zeros(0, 4);
    return;
end
valid = boxes(:, 3) > 0 & boxes(:, 4) > 0 & all(isfinite(boxes), 2);
boxes = boxes(valid, :);
end
