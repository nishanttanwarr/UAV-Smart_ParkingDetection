function visualizeEnvironment(fig, config, parkingArea)
%% visualizeEnvironment - Adds environmental visualization to the 3D view
% Input: fig - figure structure
%        config - configuration with weather data
%        parkingArea - parking area structure

    axes(fig.ax3d);
    hold on;
    
    % Draw wind direction arrow
    windSpeed = config.weather.windSpeed;
    windDir = deg2rad(config.weather.windDirection);
    
    % Position wind arrow in upper corner of parking area
    arrowStart = [parkingArea.dimensions(1) * 0.8, ...
                  parkingArea.dimensions(2) * 0.9, ...
                  config.cruiseAltitude * 1.2];
    
    % Scale arrow based on wind speed
    arrowLength = windSpeed * 2;
    arrowEnd = arrowStart + [arrowLength * cos(windDir), ...
                            arrowLength * sin(windDir), 0];
    
    % Draw main arrow
    arrow = plot3([arrowStart(1), arrowEnd(1)], ...
                  [arrowStart(2), arrowEnd(2)], ...
                  [arrowStart(3), arrowEnd(3)], ...
                  'c-', 'LineWidth', 3);
    
    % Add arrowhead
    arrowheadSize = 1;
    perpDir = [-sin(windDir), cos(windDir), 0];
    arrowhead1 = arrowEnd - [cos(windDir), sin(windDir), 0] * arrowheadSize + perpDir * arrowheadSize * 0.5;
    arrowhead2 = arrowEnd - [cos(windDir), sin(windDir), 0] * arrowheadSize - perpDir * arrowheadSize * 0.5;
    
    plot3([arrowEnd(1), arrowhead1(1)], [arrowEnd(2), arrowhead1(2)], ...
          [arrowEnd(3), arrowhead1(3)], 'c-', 'LineWidth', 3);
    plot3([arrowEnd(1), arrowhead2(1)], [arrowEnd(2), arrowhead2(2)], ...
          [arrowEnd(3), arrowhead2(3)], 'c-', 'LineWidth', 3);
    
    % Add wind speed label
    text(arrowStart(1), arrowStart(2), arrowStart(3) + 2, ...
         sprintf('Wind: %.1f m/s', windSpeed), ...
         'Color', 'cyan', 'FontSize', 10, 'FontWeight', 'bold');
    
    % Draw temperature indicator (sun representation)
    temp = config.weather.temperature;
    sunPos = [parkingArea.dimensions(1) * 0.1, ...
              parkingArea.dimensions(2) * 0.9, ...
              config.cruiseAltitude * 1.2];
    
    % Sun color based on temperature
    if temp < 15
        sunColor = [0.6, 0.8, 1]; % Cool blue
    elseif temp < 25
        sunColor = [1, 1, 0.5]; % Warm yellow
    else
        sunColor = [1, 0.6, 0.2]; % Hot orange
    end
    
    % Draw sun circle
    theta = linspace(0, 2*pi, 20);
    sunRadius = 1.5;
    sunX = sunPos(1) + sunRadius * cos(theta);
    sunY = sunPos(2) + sunRadius * sin(theta);
    sunZ = repmat(sunPos(3), size(theta));
    
    plot3(sunX, sunY, sunZ, 'Color', sunColor, 'LineWidth', 3);
    
    % Add temperature label
    text(sunPos(1), sunPos(2), sunPos(3) - 2, ...
         sprintf('%.1f°C', temp), ...
         'Color', sunColor, 'FontSize', 10, 'FontWeight', 'bold', ...
         'HorizontalAlignment', 'center');
    
    % Add cloud coverage visualization if significant
    if config.weather.cloudCover > 0.2
        numClouds = ceil(config.weather.cloudCover * 5);
        for i = 1:numClouds
            cloudX = rand() * parkingArea.dimensions(1);
            cloudY = rand() * parkingArea.dimensions(2);
            cloudZ = config.cruiseAltitude * (1.3 + rand() * 0.2);
            
            % Simple cloud representation
            for j = 1:3
                plot3(cloudX + (j-2), cloudY, cloudZ, 'o', ...
                      'Color', [0.8, 0.8, 0.8], 'MarkerSize', 8, ...
                      'MarkerFaceColor', [0.9, 0.9, 0.9]);
            end
        end
    end
end