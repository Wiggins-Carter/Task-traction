function [starts, ends] = axisBlocks(nPixels, nBlocks)
edges = round(linspace(0, nPixels, nBlocks + 1));
starts = edges(1:end-1) + 1;
ends = edges(2:end);
ends = max(ends, starts);
end
