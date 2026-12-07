function ev_write_csv(file, R)
%EV_WRITE_CSV  Struct array -> CSV (also the data set for surrogate training).
f = fieldnames(R);
fid = fopen(file, 'w');
if fid < 0, error('Cannot write %s (is it open in Excel?)', file); end
fprintf(fid, '%s,', f{1:end-1});  fprintf(fid, '%s\n', f{end});
for k = 1:numel(R)
    for j = 1:numel(f)
        v = R(k).(f{j});
        if ischar(v), fprintf(fid, '%s', v); else, fprintf(fid, '%.8g', v); end
        if j < numel(f), fprintf(fid, ','); else, fprintf(fid, '\n'); end
    end
end
fclose(fid);
end
