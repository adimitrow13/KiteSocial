using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace KiteSocial.API.Data.Migrations
{
    /// <inheritdoc />
    public partial class AddSpotSportsAndVtmisMapping : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<string>(
                name: "ShortName",
                table: "Spots",
                type: "TEXT",
                maxLength: 80,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "SportsCsv",
                table: "Spots",
                type: "TEXT",
                maxLength: 200,
                nullable: false,
                defaultValue: "Кайт");

            migrationBuilder.AddColumn<string>(
                name: "VtmisStationId",
                table: "Spots",
                type: "TEXT",
                maxLength: 50,
                nullable: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "ShortName",
                table: "Spots");

            migrationBuilder.DropColumn(
                name: "SportsCsv",
                table: "Spots");

            migrationBuilder.DropColumn(
                name: "VtmisStationId",
                table: "Spots");
        }
    }
}
