
# open libraries
library(readxl)
library(tidyr)
library(dplyr)
library(stringr)
library(stringi)
library(lubridate)
library(ISOweek)
library(ggplot2)
library(cowplot)


# --- 1. Explore dengue data ----

com_den_wide <- read_excel("/Users/lshks26/Documents/DENV_DMOSS_commune_Data/Vietnam Commune/Tinh_Moi_Xa_Moi_SoMac_QRY_SOURCE_COUNT_REPORT_2016_2019_En.xlsx")

head(com_den_wide)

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


# ---- 2. Explore Spatial data files ----

library(terra)
library(sf)

commune <- st_read("00_Data/Vietnam Commune/Vietnam Commune - 34.shp")
commune_v <- vect("00_Data/Vietnam Commune/Vietnam Commune - 34.shp")


# look at data
# Structure and attribute table

names(commune)         # column names
nrow(commune)          # number of polygons/features
str(commune)

# Geometry-specific info
st_geometry_type(commune)   # multipolygon
st_crs(commune)             # coordinate reference system - WGS 84 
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
      TRUE ~ NA_character_
    ),
    xa_moi_clean = str_remove(`Xã mới`, "^(Thị trấn|Phường|Xã|Đặc khu) ")
  )

  #Check: 
    table(com_den_long$loai, useNA = "always") # this seems LARGE = 3184 but is only 1.3%
    head(com_den_long %>% select(`Xã mới`, loai, xa_moi_clean), 10) # looks correct 
    com_den_long %>% filter(is.na(loai)) %>% distinct(`Xã mới`)
    # 15 that look correct but are not coded and 1 that is differnt 
      problem_names <- com_den_long %>% 
        filter(is.na(loai)) %>% 
        distinct(`Xã mới`) %>% 
        pull(`Xã mới`)
      
    # does str_starts even fire? no they do not 
      tibble(
        name = problem_names,
        starts_Xa = str_starts(problem_names, "Xã "),
        starts_Phuong = str_starts(problem_names, "Phường "),
        starts_ThiTran = str_starts(problem_names, "Thị trấn "),
        starts_DacKhu = str_starts(problem_names, "Đặc khu ")
      )
    
    # raw bytes comparison: they match
    charToRaw(com_den_long %>% filter(str_detect(`Xã mới`, "Cổ Đạm")) %>% pull(`Xã mới`) %>% .[1])
    charToRaw("Xã Cổ Đạm")   # your literal string, for comparison
    
    # Check for a non-breaking space specifically - none
    com_den_long %>% 
      filter(is.na(loai)) %>% 
      distinct(`Xã mới`) %>%
      mutate(has_nbsp = str_detect(`Xã mới`, "\u00A0"))
    
    # compare encoding: same UTF-8
    Encoding(problem_names)
    Encoding(com_den_long$`Xã mới`[1])   # compare to a row that worked fine
    
    # find exact missmatch for 1 example: 
    x <- problem_names[1]
    x
    y <- "Xã Cổ Đạm"
    y
    which(utf8ToInt(x) != utf8ToInt(y))
    
# create consitient coding 
    com_den_long <- com_den_long %>%
      mutate(`Xã mới` = stri_trans_nfc(`Xã mới`))

# are there any commune names in the dengue data that are not in the .shp?
missing_communes <- com_den_long %>%
  distinct(`Xã mới`, `Tỉnh mới`) %>%
  filter(!`Xã mới` %in% commune$ten_xa)

charToRaw(com_den_long %>% filter(str_detect(`Xã mới`, "Cổ Đạm")) %>% pull(`Xã mới`) %>% .[1])
charToRaw("Xã Cổ Đạm") 

