function [boxes, fullDrive] = modulationBoxes(predBoxes, prevBoxes, memoryBoxes, stepId)
fullDrive = false;
boxes = cleanBoxes(predBoxes);
if isempty(boxes)
    boxes = cleanBoxes(prevBoxes);
end
if isempty(boxes)
    boxes = cleanBoxes(memoryBoxes);
end
if isempty(boxes) && stepId == 1
    fullDrive = true;
end
end

function boxes = cleanBoxes(boxes)
if isempty(boxes)
    boxes = zeros(0,4);
    return;
end
boxes = double(boxes);
if size(boxes,2) > 4
    boxes = boxes(:,1:4);
end
if size(boxes,2) ~= 4
    boxes = zeros(0,4);
    return;
end
ok = boxes(:,3) > 0 & boxes(:,4) > 0 & all(isfinite(boxes),2);
boxes = boxes(ok,:);
end
