# syntax=docker/dockerfile:1

# .NET 11 GA (net11.0, C# 15 union types). The floating 11.0 tags pick up servicing
# patches; global.json (11.0.100 + rollForward latestFeature) accepts any 11.0 SDK.
FROM mcr.microsoft.com/dotnet/sdk:11.0 AS build
WORKDIR /src

# Restore against the SDK pin + centralized build props, then the csprojs only,
# so the restore layer caches independently of source changes.
COPY global.json Directory.Build.props NuGet.config ./
COPY local-nuget/ local-nuget/
COPY src/MerEllerMindre.Domain/MerEllerMindre.Domain.csproj src/MerEllerMindre.Domain/
COPY src/MerEllerMindre.Web/MerEllerMindre.Web.csproj src/MerEllerMindre.Web/
RUN dotnet restore src/MerEllerMindre.Web/MerEllerMindre.Web.csproj

# Copy the rest and publish. The Domain csproj copies data/**/*.csv to output, so
# the question packs land in /app/publish/data/packs beside the assembly.
COPY . .
RUN dotnet publish src/MerEllerMindre.Web/MerEllerMindre.Web.csproj -c Release -o /app/publish

FROM mcr.microsoft.com/dotnet/aspnet:11.0 AS runtime
WORKDIR /app
COPY --from=build /app/publish ./
EXPOSE 8080
ENV ASPNETCORE_URLS=http://+:8080
ENTRYPOINT ["dotnet", "MerEllerMindre.Web.dll"]
