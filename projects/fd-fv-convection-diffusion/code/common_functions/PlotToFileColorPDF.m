function PlotToFileColorPDF(gcf,filename,x,y)
% Provided by Prof. Harry B. Bingham, DTU course 41317
%
% Print the current plot at size (x,y) to an eps file
%
set(gcf,'PaperUnits','centimeters')
set(gcf,'PaperSize',[x,y])
set(gcf,'PaperPositionMode','manual')
set(gcf,'PaperPosition',[0,0,x,y]);
set(gcf, 'renderer', 'painters');
print('-dpdf',filename)