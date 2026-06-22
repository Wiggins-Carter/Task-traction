function writeNpyInt32(filename, data)
data = int32(data);
if isempty(data)
    data = zeros(0, 4, 'int32');
end
if size(data, 2) ~= 4
    data = reshape(data, [], 4);
end
shapeText = sprintf('(%d, %d)', size(data,1), size(data,2));
headerBase = sprintf('{''descr'': ''<i4'', ''fortran_order'': False, ''shape'': %s, }', shapeText);
pad = 16 - mod(10 + length(headerBase) + 1, 16);
if pad == 16, pad = 0; end
header = [headerBase, repmat(' ', 1, pad), char(10)];
fid = fopen(filename, 'w', 'ieee-le');
if fid < 0
    error('Cannot write file: %s', filename);
end
c = onCleanup(@() fclose(fid)); %#ok<NASGU>
fwrite(fid, uint8([147, double('NUMPY')]), 'uint8');
fwrite(fid, uint8([1, 0]), 'uint8');
fwrite(fid, uint16(length(header)), 'uint16');
fwrite(fid, uint8(header), 'uint8');
fwrite(fid, data.', 'int32');
end
