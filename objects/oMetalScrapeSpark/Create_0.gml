/// oMetalScrapeSpark — Create

// ====================================================
// SPARK MODE
//
// False = Original player scraping
// True  = Heavy demolition ball scraping
// ====================================================

heavy_scrape = false;


// ====================================================
// MOVEMENT
// ====================================================

spark_vx = 0;

spark_vy = random_range(-0.65, -0.10);

spark_gravity = 0.08;


// ====================================================
// LIFETIME
// ====================================================

spark_life = irandom_range(5, 10);
spark_life_max = spark_life;


// ====================================================
// APPEARANCE
// ====================================================

var _roll = random(1);

if (_roll < 0.70)
{
    spark_colour = make_colour_rgb(255, 220, 65);
    spark_size = irandom_range(2, 4);
}
else if (_roll < 0.90)
{
    spark_colour = make_colour_rgb(255, 165, 35);
    spark_size = irandom_range(1, 2);
}
else
{
    spark_colour = make_colour_rgb(255, 250, 195);
    spark_size = irandom_range(2, 3);
}


// ====================================================
// PLAYER RICOCHET — CONFIGURATION
// ====================================================

spark_player_collision = true;

spark_bounce_strength = 1.5;

spark_bounce_variation = 20;

spark_bounce_min_speed = 0.8;

spark_bounce_life = 8;

spark_secondary_chance = 0.20;

spark_secondary_min = 1;
spark_secondary_max = 3;

spark_contact_flash_frames = 3;


// ====================================================
// PLAYER RICOCHET — STATE
// ====================================================

spark_has_bounced = false;

spark_secondary = false;

spark_contact_timer = 0;

spark_contact_x = x;
spark_contact_y = y;

spark_contact_player = noone;

spark_contact_offset_x = 0;
spark_contact_offset_y = 0;


// ====================================================
// INTERNAL
// ====================================================

spark_first_step = true;

// ====================================================
// IMPACT SPARK — CONFIGURATION AND STATE
// ====================================================

impact_spark = false;

spark_impact_platform = noone;

spark_floor_bounces = 0;