# Build stage
FROM mcr.microsoft.com/dotnet/sdk:9.0 AS build
WORKDIR /src
COPY ["EduSpaceReservas.Api.csproj", "./"]
RUN dotnet restore "EduSpaceReservas.Api.csproj"
COPY . .
RUN dotnet publish "EduSpaceReservas.Api.csproj" -c Release -o /app/publish /p:UseAppHost=false

# Runtime stage
FROM mcr.microsoft.com/dotnet/aspnet:9.0 AS final
WORKDIR /app
ENV ASPNETCORE_URLS=http://+:8080
EXPOSE 8080
COPY --from=build /app/publish .
ENTRYPOINT ["dotnet", "EduSpaceReservas.Api.dll"]
