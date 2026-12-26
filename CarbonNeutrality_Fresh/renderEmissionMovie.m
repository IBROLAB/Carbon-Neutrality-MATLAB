function renderEmissionMovie(T,dataDir,out)
%RENDEREMISSIONMOVIE Historical country totals followed by an illustrative phaseout.
shape=fullfile(dataDir,'boundaries','ne_110m_admin_0_countries.shp');
B=shaperead(shape,'UseGeoCoords',true);
iso=string(T.('ISO 3166-1 alpha-3')); codes=string({B.ISO_A3_EH})';
years=(1990:2050)'; values=nan(numel(B),numel(years));
for k=1:height(T)
    if T.Year(k)<1990 || T.Year(k)>2020, continue; end
    idx=find(codes==iso(k));
    if ~isempty(idx), values(idx,T.Year(k)-1989)=T.Total(k); end
end
for t=32:numel(years)
    values(:,t)=values(:,31)*max(0,(2050-years(t))/30);
end
f=figure('Visible','off','Color','w','Position',[100 100 960 540]);
cleanup=onCleanup(@() close(f));
ax=axes(f); hold(ax,'on'); axis(ax,[-180 180 -65 85]); axis(ax,'manual');
set(ax,'Color',[0.93 0.96 0.98],'XTick',[],'YTick',[],'Position',[0.04 0.13 0.84 0.76]);
colors=parula(256); colormap(ax,colors); maxValue=max(values,[],'all','omitnan');
clim(ax,[0 log1p(maxValue)]); cb=colorbar(ax); cb.Label.String='Mt CO2/year (log scale)';
ticks=[0 1 10 100 1000 10000]; ticks=ticks(ticks<=maxValue);
cb.Ticks=log1p(ticks); cb.TickLabels=string(ticks);
patches=gobjects(numel(B),1);
for k=1:numel(B)
    patches(k)=patch(ax,'XData',B(k).Lon,'YData',B(k).Lat,'FaceColor',[0.75 0.75 0.75], ...
        'EdgeColor',[0.45 0.45 0.45],'LineWidth',0.35);
end
v=VideoWriter(fullfile(out,'global_emissions.mp4'),'MPEG-4'); v.FrameRate=5; open(v);
try
    for t=1:numel(years)
        for k=1:numel(B)
            if isfinite(values(k,t)) && values(k,t)>=0
                colorIndex=1+round(255*log1p(values(k,t))/log1p(maxValue));
                set(patches(k),'FaceColor',colors(colorIndex,:));
            else
                set(patches(k),'FaceColor',[0.75 0.75 0.75]);
            end
        end
        if years(t)<=2020, label='Historical'; else, label='Illustrative phaseout'; end
        title(ax,sprintf('%d | %s',years(t),label)); drawnow;
        writeVideo(v,frame2im(getframe(f)));
    end
    close(v);
catch ME
    close(v); rethrow(ME);
end
end
