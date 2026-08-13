
# open libraries
library(readxl)
library(tidyr)
library(dplyr)
library(stringr)
library(stringi)
library(lubridate)
library(ISOweek)
library(wktmo)
library(ggplot2)
library(cowplot)

library(terra)
library(sf)

# --- 1. Explore dengue data ----

com_den_wide <- read_excel("/Users/lshks26/Documents/DENV_DMOSS_commune_Data/Vietnam Commune/Tinh_Moi_Xa_Moi_SoMac_QRY_SOURCE_COUNT_REPORT_2016_2019_En.xlsx")

str(com_den_wide)

com_den_long <- com_den_wide%>%
  pivot_longer(
    cols = starts_with("20"), 
    names_to = "Date",
    values_to = "Cases") %>%
  mutate(
    Year = as.integer(str_split_fixed(Date, "-", 2)[, 1]),
    Week = as.integer(str_split_fixed(Date, "-", 2)[, 2]),
    Date  = ISOweek2date(paste0(Year, "-W", sprintf("%02d", Week), "-1")),
    Month = month(Date)
  )

str(com_den_long)

length(unique(com_den_long$Commune))
# 1369 communes in data set

# number of weeks per year
com_den_long %>%
  group_by(Province,Commune,Year) %>%
  summarise(
    weeks = length(unique(Week))
  ) %>%
  ggplot(aes(x= Year,  y = Commune, fill = as.factor(weeks))) +
    geom_tile() + 
    theme_cowplot()

# location of gaps in 2016
com_den_long %>%
  filter(Year == 2016) %>%
  ggplot(aes(x= Week,  y = Commune, fill = Cases)) +
  geom_tile() + 
  theme_cowplot()

# create consistent coding 
com_den_long <- com_den_long %>%
  mutate(`Xã mới` = stri_trans_nfc(`Xã mới`)) |>

# ---- 2. Explore Spatial data files ----

commune <- st_read("/Users/lshks26/Documents/DENV_DMOSS_commune_Data/Vietnam Commune/Vietnam Commune - 34.shp")
commune_v <- vect("/Users/lshks26/Documents/DENV_DMOSS_commune_Data/Vietnam Commune/Vietnam Commune - 34.shp")


# look at data
# Structure and attribute table

names(commune)         # column names
nrow(commune)          # number of polygons/features


# Geometry-specific info
# st_geometry_type(commune)   # multipolygon
# st_crs(commune)             # coordinate reference system - WGS 84 
st_bbox(commune)            # bounding box

# Visual check
plot(st_geometry(commune))  # plots just the shapes, no fill by attribute
  # Check: while present there will need to be some visual improvements

#---- 3. Check overlap and commune identity -----
# move loai out of the xa moi (commune) column
com_den_long <- com_den_long %>%
  mutate(
    loai = case_when(
      str_starts(`Xã mới`, "Thị trấn ") ~ "Thị trấn",
      str_starts(`Xã mới`, "Phường ")   ~ "Phường",
      str_starts(`Xã mới`, "Xã ")       ~ "Xã",
      str_starts(`Xã mới`, "Đặc khu ")       ~ "Đặc khu", # added after inital review of types
      str_starts(`Xã mới`, "Thượng ")       ~ "Thượng", # added after inital review of types
      TRUE ~ NA_character_
    ),
    ten_xa = str_remove(`Xã mới`, "^(Thị trấn|Phường|Xã|Đặc khu) ")
  )

  #Check: 
    table(com_den_long$loai, useNA = "always") # this seems LARGE = 3184 but is only 1.3%
    head(com_den_long %>% select(`Xã mới`, loai, ten_xa), 10) # looks correct 
    com_den_long %>% filter(is.na(loai)) %>% distinct(`Xã mới`)

# are there any commune names in the dengue data that are not in the .shp?

count(com_den_long %>%
         distinct(`ten_xa`))
# 1489 -- distinct communes in dengue data

length(unique(commune$ten_xa))
# 2849 -- in the .shp file. this make sense as the dengue data is for the south


#---- 4. add dengue data to .shp file -----

# x = commune y = dengue
# this is weekly data still, including the 40wks in 2016 
commune_dengue <- commune |>
  right_join(com_den_long,
             by = "ten_xa", "loai",
             relationship = "many-to-many")

#---- 5. calculate incidence -----

# this would be weekly 
commune_dengue <- commune_dengue |>
  mutate(
    Incidence = Cases/dan_so
  )
  # Check: 

# limit data to complete years  
commune_dengue_complete <- com_den_long|>
  filter(Year > 2016)

# create monthly variable map
monthly_var_map <- commune_dengue_complete |>
  select(Province,loai,ten_xa,Year,Month) |>
  unique()

monthly_cases <- weekToMonth(
  commune_dengue_complete$Cases,
  year = 2017,
  wkIndex = 1, 
  wkMethod = "epiMon"
)

#---- 5.  -----

plot(st_geometry(commune)) 